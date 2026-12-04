module TicketProviders
  class TicketTailor
    BASE_URL = "https://api.tickettailor.com/v1".freeze
    PAGE_SIZE = 100

    def self.key
      "ticket_tailor"
    end

    def self.label
      "Ticket Tailor"
    end

    def self.configured?
      ENV["TICKET_TAILOR_API_KEY"].present?
    end

    delegate :key, to: :class

    def events
      all_pages("/events").map do |event|
        ExternalEvent.new(
          id: event[:id],
          name: event[:name],
          starts_at: starts_at(event[:start]),
        )
      end
    end

    def checked_in_attendees(event_id)
      all_pages("/issued_tickets", event_id:, status: "valid").
        select { |ticket| ticket[:status] == "valid" && ticket[:checked_in].to_s == "true" }.
        map { |ticket| to_attendee(ticket) }
    end

    private

    def starts_at(start)
      return if start.blank?

      if start[:iso].present?
        Time.zone.parse(start[:iso])
      elsif start[:unix].present?
        Time.zone.at(start[:unix])
      end
    end

    def to_attendee(ticket)
      ExternalAttendee.new(
        id: ticket[:id],
        name: name(ticket),
        email: ticket[:email],
        discord_name: discord_name(ticket),
      )
    end

    def name(ticket)
      ticket[:full_name].presence ||
        [ticket[:first_name], ticket[:last_name]].compact_blank.join(" ").presence
    end

    def discord_name(ticket)
      answer = Array(ticket[:custom_questions]).detect do |custom_question|
        TicketProviders.discord_name_question?(custom_question[:question])
      end

      answer && answer[:answer].presence
    end

    # Ticket Tailor paginates with a cursor: pass the last ID seen as
    # starting_after until links.next is empty.
    def all_pages(path, params = {})
      results = []
      starting_after = nil

      loop do
        page_params = params.merge(limit: PAGE_SIZE)
        page_params[:starting_after] = starting_after if starting_after
        body = get_json("#{BASE_URL}#{path}", page_params)

        data = body[:data] || []
        results.concat(data)
        break if data.empty? || body.dig(:links, :next).blank?

        starting_after = data.last[:id]
      end

      results
    end

    def get_json(url, params)
      response = HTTP.
                 basic_auth(user: ENV.fetch("TICKET_TAILOR_API_KEY"), pass: "").
                 headers(accept: "application/json").
                 get(url, params:)

      if response.status != 200
        raise RequestError, "Error requesting #{url}: #{response.status}"
      end

      FastJsonparser.parse(response.body.to_s)
    rescue HTTP::Error => e
      raise RequestError, "Could not reach Ticket Tailor: #{e.message}"
    end
  end
end
