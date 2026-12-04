class Event < ApplicationRecord
  validates :name, :date, :external_event_id, :provider, presence: true
  validates :provider, inclusion: { in: ->(_) { TicketProviders.keys } }
  validates :external_event_id, uniqueness: { scope: :provider }

  has_many :attendees
  has_many :giveaways
  has_many :winners

  def provider_label
    TicketProviders.find(provider).label
  end

  def attendees_without_wins
    attendees.
      where.not(id: winners.select(:attendee_id)).
      order(:name)
  end
end
