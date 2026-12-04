require "rails_helper"

RSpec.describe EventSynchronizer do
  let(:starts_at) { Time.zone.parse("2025-01-15 18:30") }
  let(:provider) do
    instance_double(
      TicketProviders::Tito,
      key: "tito",
      events: [TicketProviders::ExternalEvent.new(id: "meetup-jan", name: "January Meetup", starts_at:)],
    )
  end

  it "creates events from the provider" do
    expect { described_class.new(provider).sync }.to change(Event, :count).by(1)

    event = Event.last
    expect(event.provider).to eq("tito")
    expect(event.external_event_id).to eq("meetup-jan")
    expect(event.name).to eq("January Meetup")
    expect(event.date).to eq(starts_at)
  end

  it "updates events that already exist" do
    existing = create(:event, provider: "tito", external_event_id: "meetup-jan", name: "Old name")

    expect { described_class.new(provider).sync }.not_to change(Event, :count)
    expect(existing.reload.name).to eq("January Meetup")
  end
end
