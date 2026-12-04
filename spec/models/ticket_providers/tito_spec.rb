require "rails_helper"

RSpec.describe TicketProviders::Tito do
  subject(:tito) { described_class.new }

  let(:base_url) { "https://api.tito.io/v3/acct" }

  around do |example|
    with_env("TITO_ACCOUNT_ID" => "acct", "TITO_API_KEY" => "secret") { example.run }
  end

  def json_fixture(name)
    file_fixture("tito/#{name}.json").read
  end

  def stub_tito(url, fixture, query: {})
    stub_request(:get, url).
      with(query:, headers: { "Authorization" => "Token token=secret" }).
      to_return(status: 200, body: json_fixture(fixture))
  end

  describe ".configured?" do
    it "is true when the account id and API key are set" do
      expect(described_class).to be_configured
    end

    it "is false when the API key is missing" do
      with_env("TITO_API_KEY" => nil) do
        expect(described_class).not_to be_configured
      end
    end
  end

  describe "#events" do
    it "returns every page of events as ExternalEvents" do
      stub_tito("#{base_url}/events", "events_page_1")
      stub_tito("#{base_url}/events", "events_page_2", query: { "page[number]" => "2" })

      events = tito.events

      expect(events.map(&:id)).to contain_exactly("keyboard-meetup-jan", "keyboard-meetup-feb")
      expect(events.first.name).to eq("Keyboard Meetup January")
      expect(events.first.starts_at).to eq(Time.zone.parse("2025-01-15 18:30"))
    end

    it "raises a RequestError when Tito responds with an error" do
      stub_request(:get, "#{base_url}/events").to_return(status: 401)

      expect { tito.events }.to raise_error(TicketProviders::RequestError, /401/)
    end

    it "raises a RequestError when Tito can't be reached" do
      stub_request(:get, "#{base_url}/events").to_raise(HTTP::ConnectionError)

      expect { tito.events }.to raise_error(TicketProviders::RequestError, /Could not reach Tito/)
    end
  end

  describe "#checked_in_attendees" do
    before do
      stub_tito("#{base_url}/meetup/checkin_lists", "checkin_lists")
      stub_tito("https://checkin.tito.io/checkin_lists/chk_abc123/checkins", "checkins")
      stub_tito("#{base_url}/meetup/tickets", "tickets", query: { expand: "answers,questions" })
    end

    it "returns only checked-in tickets" do
      expect(tito.checked_in_attendees("meetup").map(&:id)).to eq([101, 102])
    end

    it "maps name and email" do
      ada = tito.checked_in_attendees("meetup").first

      expect(ada.name).to eq("Ada Lovelace")
      expect(ada.email).to eq("ada@example.com")
    end

    it "reads the answer to the Discord name question, not the first question" do
      ada, grace = tito.checked_in_attendees("meetup")

      expect(ada.discord_name).to eq("ada#1815")
      expect(grace.discord_name).to be_nil
    end
  end
end
