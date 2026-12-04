class EventsController < ApplicationController
  before_action :set_event, only: %i[show sync_attendees]

  def index
    @events = Event.order(date: :desc)
  end

  def show
    @open_giveaways = @event.giveaways.open
    @drawn_giveaways = @event.giveaways.drawn
    @attendees_without_wins = @event.attendees_without_wins
  end

  def sync
    EventSynchronizer.new(TicketProviders.for(TicketProviders::Tito.key)).sync

    redirect_back_or_to(root_path, notice: "Synchronized Events")
  end

  def sync_attendees
    AttendeeSynchronizer.new(@event).sync
    redirect_back_or_to(root_path, notice: "Attendees synced")
  end

  private

  def set_event
    @event = Event.find(params.expect(:id))
  end
end
