class EventsController < ApplicationController
  before_action :set_event, only: %i[show sync_attendees]

  rescue_from TicketProviders::Error do |error|
    redirect_back_or_to(root_path, alert: error.message)
  end

  def index
    @events = Event.order(date: :desc)
    @sync_providers = TicketProviders.enabled
  end

  def show
    @open_giveaways = @event.giveaways.open
    @drawn_giveaways = @event.giveaways.drawn
    @attendees_without_wins = @event.attendees_without_wins
  end

  def sync
    provider = TicketProviders.for(sync_provider_key)
    EventSynchronizer.new(provider).sync

    redirect_back_or_to(root_path, notice: "Synchronized events from #{provider.class.label}")
  end

  def sync_attendees
    AttendeeSynchronizer.new(@event).sync
    redirect_back_or_to(root_path, notice: "Attendees synced")
  end

  private

  def set_event
    @event = Event.find(params.expect(:id))
  end

  # With only one provider configured, a sync link without a provider
  # (e.g. a bookmark from before Ticket Tailor support) still works.
  def sync_provider_key
    return params[:provider] if params[:provider].present?

    enabled = TicketProviders.enabled
    enabled.one? ? enabled.first.key : nil
  end
end
