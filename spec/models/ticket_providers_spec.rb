require "rails_helper"

RSpec.describe TicketProviders do
  describe ".enabled" do
    it "includes Tito when its env vars are set" do
      with_env("TITO_ACCOUNT_ID" => "acct", "TITO_API_KEY" => "secret") do
        expect(described_class.enabled).to include(TicketProviders::Tito)
      end
    end

    it "excludes Tito when its env vars are missing" do
      with_env("TITO_ACCOUNT_ID" => nil, "TITO_API_KEY" => nil) do
        expect(described_class.enabled).not_to include(TicketProviders::Tito)
      end
    end
  end

  describe ".for" do
    it "returns an adapter for a configured provider" do
      with_env("TITO_ACCOUNT_ID" => "acct", "TITO_API_KEY" => "secret") do
        expect(described_class.for("tito")).to be_a(TicketProviders::Tito)
      end
    end

    it "raises for an unknown provider" do
      expect { described_class.for("eventbrite") }.to raise_error(TicketProviders::UnknownProviderError)
    end

    it "raises for a provider that is not configured" do
      with_env("TITO_ACCOUNT_ID" => nil, "TITO_API_KEY" => nil) do
        expect { described_class.for("tito") }.to raise_error(TicketProviders::NotConfiguredError)
      end
    end
  end

  describe ".discord_name_question?" do
    it "matches regardless of case and surrounding whitespace" do
      expect(described_class.discord_name_question?(" discord Name ")).to be(true)
    end

    it "does not match other questions" do
      expect(described_class.discord_name_question?("Favorite switch")).to be(false)
    end
  end
end
