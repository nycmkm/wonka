module TicketProviders
  class Tito
    BASE_URL = "https://api.tito.io/v3".freeze
    CHECKIN_BASE_URL = "https://checkin.tito.io".freeze

    def self.key
      "tito"
    end

    def self.label
      "Tito"
    end

    def self.configured?
      ENV["TITO_ACCOUNT_ID"].present? && ENV["TITO_API_KEY"].present?
    end

    delegate :key, to: :class

    def events
      all_pages("/#{account_id}/events", :events).map do |event|
        ExternalEvent.new(
          id: event[:slug],
          name: event[:title],
          starts_at: Time.zone.parse("#{event[:start_date]} #{event[:start_time]}"),
        )
      end
    end

    def checked_in_attendees(event_id)
      checked_in_ticket_ids = checkins(event_id).pluck(:ticket_id)

      tickets(event_id).
        select { |ticket| checked_in_ticket_ids.include?(ticket[:id]) }.
        map { |ticket| to_attendee(ticket) }
    end

    private

    def to_attendee(ticket)
      ExternalAttendee.new(
        id: ticket[:id],
        name: ticket[:name],
        email: ticket[:email],
        discord_name: discord_name(ticket),
      )
    end

    def discord_name(ticket)
      question = Array(ticket[:questions]).detect { |q| TicketProviders.discord_name_question?(q[:title]) }
      return unless question

      answer = Array(ticket[:answers]).detect { |a| a[:question_id] == question[:id] }
      answer && answer[:response]
    end

    def checkins(event_id)
      checkin_list = all_pages("/#{account_id}/#{event_id}/checkin_lists", :checkin_lists).first
      return [] unless checkin_list

      get_json("#{CHECKIN_BASE_URL}/checkin_lists/#{checkin_list[:slug]}/checkins")
    end

    def tickets(event_id)
      all_pages("/#{account_id}/#{event_id}/tickets", :tickets, expand: "answers,questions")
    end

    def all_pages(path, key, params = {})
      results = []
      page = nil

      loop do
        page_params = page ? params.merge("page[number]" => page) : params
        body = get_json("#{BASE_URL}#{path}", page_params)

        results.concat(body[key])
        page = body.dig(:meta, :next_page)
        break unless page
      end

      results
    end

    def get_json(url, params = {})
      response = HTTP.
                 auth("Token token=#{ENV.fetch("TITO_API_KEY")}").
                 headers(accept: "application/json").
                 get(url, params:)

      if response.status != 200
        raise RequestError, "Error requesting #{url}: #{response.status}"
      end

      FastJsonparser.parse(response.body.to_s)
    rescue HTTP::Error => e
      raise RequestError, "Could not reach Tito: #{e.message}"
    end

    def account_id
      ENV.fetch("TITO_ACCOUNT_ID")
    end
  end
end
