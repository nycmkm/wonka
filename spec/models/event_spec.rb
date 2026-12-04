require "rails_helper"

RSpec.describe Event do
  describe "validations" do
    let(:valid_attributes) do
      {
        name: "Pluto Keyboard Meetup 2056",
        date: Time.parse("January 1, 2056 3:00pm"),
        external_event_id: "ev_#{rand(100_000)}",
        provider: "tito",
      }
    end

    it "validates uniqueness of external_event_id within a provider" do
      attributes = valid_attributes.merge(external_event_id: "ev_2")

      Event.create!(attributes)

      event = Event.new(attributes)
      expect(event).not_to be_valid
      expect(event.errors[:external_event_id]).to include("has already been taken")
    end

    it "scopes external_event_id uniqueness to the provider" do
      expect(build(:event)).to validate_uniqueness_of(:external_event_id).scoped_to(:provider)
    end

    it "validates presence of provider" do
      event = Event.new(valid_attributes.except(:provider))
      expect(event).not_to be_valid
      expect(event.errors).to include(:provider)
    end

    it "validates provider is a known ticket provider" do
      event = Event.new(valid_attributes.merge(provider: "eventbrite"))
      expect(event).not_to be_valid
      expect(event.errors).to include(:provider)
    end

    it "validates presence of name" do
      event = Event.new(valid_attributes.except(:name))
      expect(event).not_to be_valid
      expect(event.errors).to include(:name)
    end

    it "validates presence of date" do
      event = Event.new(valid_attributes.except(:date))
      expect(event).not_to be_valid
      expect(event.errors).to include(:date)
    end

    it "validates presence of external_event_id" do
      event = Event.new(valid_attributes.except(:external_event_id))
      expect(event).not_to be_valid
      expect(event.errors).to include(:external_event_id)
    end
  end

  describe "#provider_label" do
    it "returns the provider's display name" do
      expect(build(:event, provider: "tito").provider_label).to eq("Tito")
    end
  end

  describe "#attendees_without_wins" do
    let(:event) { create(:event) }
    let!(:giveaway) { create(:giveaway, event:) }

    it "returns attendees without wins ordered by name" do
      winner_attendee = create(:attendee, event:, name: "Zed")
      amy = create(:attendee, event:, name: "Amy")
      ben = create(:attendee, event:, name: "Ben")

      Winner.create!(event:, giveaway:, attendee: winner_attendee)

      expect(event.attendees_without_wins).to eq([amy, ben])
    end

    it "returns all attendees when no winners exist" do
      attendees = [
        create(:attendee, event:, name: "Charlie"),
        create(:attendee, event:, name: "Beatrice"),
      ]

      expect(event.attendees_without_wins).to eq(attendees.sort_by(&:name))
    end
  end
end
