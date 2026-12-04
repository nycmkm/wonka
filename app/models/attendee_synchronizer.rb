class AttendeeSynchronizer
  def initialize(event, provider: TicketProviders.for(TicketProviders::Tito.key))
    @event = event
    @provider = provider
  end

  def sync
    provider.checked_in_attendees(event.external_event_id).each do |ex_attendee|
      next if ex_attendee.email.blank? || ex_attendee.name.blank?

      attendee = Attendee.find_or_initialize_by(event_id: event.id, external_id: ex_attendee.id)
      attendee.email = ex_attendee.email
      attendee.name = ex_attendee.name
      attendee.discord_name = ex_attendee.discord_name
      attendee.save!
    end
  end

  private

  attr_reader :event, :provider
end
