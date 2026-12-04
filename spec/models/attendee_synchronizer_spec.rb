require "rails_helper"

RSpec.describe AttendeeSynchronizer do
  let(:event) { create(:event, external_event_id: "meetup-jan") }
  let(:ex_attendees) do
    [
      TicketProviders::ExternalAttendee.new(id: 101, name: "Ada Lovelace", email: "ada@example.com", discord_name: "ada#1815"),
      TicketProviders::ExternalAttendee.new(id: 102, name: "Grace Hopper", email: "grace@example.com", discord_name: nil),
      TicketProviders::ExternalAttendee.new(id: 103, name: "", email: "blank@example.com", discord_name: nil),
      TicketProviders::ExternalAttendee.new(id: 104, name: "No Email", email: nil, discord_name: nil),
    ]
  end
  let(:provider) { instance_double(TicketProviders::Tito, checked_in_attendees: ex_attendees) }

  def sync
    described_class.new(event, provider:).sync
  end

  it "asks the provider for the event's checked-in attendees" do
    sync

    expect(provider).to have_received(:checked_in_attendees).with("meetup-jan")
  end

  it "creates attendees, skipping those without a name or email" do
    expect { sync }.to change(event.attendees, :count).by(2)

    ada = event.attendees.find_by(name: "Ada Lovelace")
    expect(ada.email).to eq("ada@example.com")
    expect(ada.discord_name).to eq("ada#1815")
  end

  it "updates attendees that already exist" do
    existing = create(:attendee, event:, external_id: "101", name: "Old name")

    expect { sync }.to change(event.attendees, :count).by(1)
    expect(existing.reload.name).to eq("Ada Lovelace")
  end

  it "uses the event's own provider by default" do
    allow(TicketProviders).to receive(:for).with("tito").and_return(provider)

    described_class.new(event).sync

    expect(provider).to have_received(:checked_in_attendees).with("meetup-jan")
  end
end
