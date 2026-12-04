class EventSynchronizer
  def initialize(provider)
    @provider = provider
  end

  def sync
    provider.events.each do |ex_event|
      event = Event.find_or_initialize_by(external_event_id: ex_event.id)
      event.name = ex_event.name
      event.date = ex_event.starts_at
      event.save!
    end
  end

  private

  attr_reader :provider
end
