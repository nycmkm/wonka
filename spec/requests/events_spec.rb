require "rails_helper"

RSpec.describe "/events" do
  let(:both_providers) do
    { "TITO_ACCOUNT_ID" => "acct", "TITO_API_KEY" => "secret", "TICKET_TAILOR_API_KEY" => "sk_test" }
  end
  let(:tito_only) do
    { "TITO_ACCOUNT_ID" => "acct", "TITO_API_KEY" => "secret", "TICKET_TAILOR_API_KEY" => nil }
  end
  let(:no_providers) do
    { "TITO_ACCOUNT_ID" => nil, "TITO_API_KEY" => nil, "TICKET_TAILOR_API_KEY" => nil }
  end
  let(:synchronizer) { instance_double(EventSynchronizer, sync: nil) }

  before do
    sign_in create(:user)
    allow(EventSynchronizer).to receive(:new).and_return(synchronizer)
  end

  describe "GET /index" do
    it "shows a single Sync button when one provider is configured" do
      with_env(tito_only) { get events_url }

      expect(response.body).to include(%(href="#{sync_events_path(provider: "tito")}"))
      expect(response.body).not_to include("Sync from")
    end

    it "shows a menu to pick the source when both providers are configured" do
      with_env(both_providers) { get events_url }

      expect(response.body).to include("Sync from Tito", "Sync from Ticket Tailor")
    end

    it "shows no sync control when no provider is configured" do
      with_env(no_providers) { get events_url }

      expect(response.body).not_to include(sync_events_path)
    end

    it "shows each event's source" do
      create(:event, provider: "ticket_tailor")

      with_env(both_providers) { get events_url }

      expect(response.body).to include("Ticket Tailor</span>")
    end
  end

  describe "GET /sync" do
    it "syncs events from the chosen provider" do
      with_env(both_providers) { get sync_events_url(provider: "ticket_tailor") }

      expect(EventSynchronizer).to have_received(:new).with(an_instance_of(TicketProviders::TicketTailor))
      expect(synchronizer).to have_received(:sync)
      expect(flash[:notice]).to eq("Synchronized events from Ticket Tailor")
    end

    it "uses the only configured provider when none is given" do
      with_env(tito_only) { get sync_events_url }

      expect(EventSynchronizer).to have_received(:new).with(an_instance_of(TicketProviders::Tito))
    end

    it "requires a provider when several are configured" do
      with_env(both_providers) { get sync_events_url }

      expect(synchronizer).not_to have_received(:sync)
      expect(flash[:alert]).to eq("Choose a ticket provider")
    end

    it "rejects an unknown provider" do
      with_env(both_providers) { get sync_events_url(provider: "eventbrite") }

      expect(synchronizer).not_to have_received(:sync)
      expect(flash[:alert]).to include("Unknown ticket provider")
    end

    it "shows an alert when the provider request fails" do
      allow(synchronizer).to receive(:sync).and_raise(TicketProviders::RequestError, "Could not reach Ticket Tailor")

      with_env(both_providers) { get sync_events_url(provider: "ticket_tailor") }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("Could not reach Ticket Tailor")
    end

    it "displays the alert message on the page" do
      allow(synchronizer).to receive(:sync).and_raise(TicketProviders::RequestError, "Could not reach Ticket Tailor")

      with_env(both_providers) do
        get sync_events_url(provider: "ticket_tailor")
        follow_redirect!
      end

      expect(response.body).to include("Could not reach Ticket Tailor")
    end

    it "rejects a provider that is not configured" do
      with_env(tito_only) { get sync_events_url(provider: "ticket_tailor") }

      expect(synchronizer).not_to have_received(:sync)
      expect(flash[:alert]).to eq("Ticket Tailor is not configured")
    end
  end

  describe "GET /sync_attendees" do
    it "shows an alert when the event's provider is no longer configured" do
      event = create(:event, provider: "ticket_tailor")

      with_env(tito_only) { get sync_attendees_event_url(event) }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("Ticket Tailor is not configured")
    end
  end
end
