require "rails_helper"

RSpec.describe TicketProviders::TicketTailor do
  subject(:ticket_tailor) { described_class.new }

  let(:base_url) { "https://api.tickettailor.com/v1" }

  around do |example|
    with_env("TICKET_TAILOR_API_KEY" => "sk_test") { example.run }
  end

  def json_fixture(name)
    file_fixture("ticket_tailor/#{name}.json").read
  end

  def stub_ticket_tailor(path, fixture, query: {})
    stub_request(:get, "#{base_url}#{path}").
      with(query: { "limit" => "100" }.merge(query), basic_auth: ["sk_test", ""]).
      to_return(status: 200, body: json_fixture(fixture))
  end

  describe ".configured?" do
    it "is true when the API key is set" do
      expect(described_class).to be_configured
    end

    it "is false when the API key is missing" do
      with_env("TICKET_TAILOR_API_KEY" => nil) do
        expect(described_class).not_to be_configured
      end
    end
  end

  describe "#events" do
    before do
      stub_ticket_tailor("/events", "events_page_1")
      stub_ticket_tailor("/events", "events_page_2", query: { "starting_after" => "ev_2001" })
    end

    it "follows the cursor through every page" do
      expect(ticket_tailor.events.map(&:id)).to contain_exactly("ev_2001", "ev_1001")
    end

    it "maps the name and start time" do
      march = ticket_tailor.events.first

      expect(march.name).to eq("Keyboard Meetup March")
      expect(march.starts_at).to eq(Time.zone.parse("2025-03-12T18:30:00-04:00"))
    end
  end

  describe "#events with an error response" do
    it "raises a RequestError" do
      stub_request(:get, "#{base_url}/events").with(query: hash_including({})).to_return(status: 401)

      expect { ticket_tailor.events }.to raise_error(TicketProviders::RequestError, /401/)
    end

    it "raises a RequestError when Ticket Tailor can't be reached" do
      stub_request(:get, "#{base_url}/events").with(query: hash_including({})).to_raise(HTTP::ConnectionError)

      expect { ticket_tailor.events }.to raise_error(TicketProviders::RequestError, /Could not reach Ticket Tailor/)
    end
  end

  describe "#checked_in_attendees" do
    let(:attendees) { ticket_tailor.checked_in_attendees("ev_2001") }

    before do
      stub_ticket_tailor("/issued_tickets", "issued_tickets", query: { "event_id" => "ev_2001", "status" => "valid" })
    end

    it "returns only checked-in tickets" do
      expect(attendees.map(&:id)).to contain_exactly("it_50198", "it_50199")
    end

    it "maps name, email and Discord name" do
      ada = attendees.first

      expect(ada.name).to eq("Ada Lovelace")
      expect(ada.email).to eq("ada@example.com")
      expect(ada.discord_name).to eq("ada#1815")
    end

    it "builds the name from first and last name when full_name is missing" do
      grace = attendees.second

      expect(grace.name).to eq("Grace Hopper")
      expect(grace.discord_name).to be_nil
    end
  end
end
