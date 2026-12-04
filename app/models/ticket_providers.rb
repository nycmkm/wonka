module TicketProviders
  DISCORD_NAME_QUESTION = "Discord name".freeze

  class Error < StandardError; end
  class RequestError < Error; end
  class UnknownProviderError < Error; end
  class NotConfiguredError < Error; end

  def self.all
    [Tito, TicketTailor]
  end

  def self.keys
    all.map(&:key)
  end

  def self.enabled
    all.select(&:configured?)
  end

  def self.find(key)
    raise UnknownProviderError, "Choose a ticket provider" if key.blank?

    all.find { |provider| provider.key == key.to_s } ||
      raise(UnknownProviderError, "Unknown ticket provider: #{key.inspect}")
  end

  def self.for(key)
    provider = find(key)

    unless provider.configured?
      raise NotConfiguredError, "#{provider.label} is not configured"
    end

    provider.new
  end

  def self.discord_name_question?(text)
    text.to_s.strip.casecmp?(DISCORD_NAME_QUESTION)
  end
end
