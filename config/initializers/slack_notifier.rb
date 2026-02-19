require 'slack-notifier'

module SlackNotifier
  if ENV['SLACK_WEBHOOK'].present?
    CLIENT = Slack::Notifier.new ENV['SLACK_WEBHOOK'] do
      defaults channel: "##{ENV['SLACK_CHANNEL']}", username: "#{ENV['SLACK_USERNAME']}"
    end
  else
    # Null object pattern - safe no-op when Slack webhook is not configured
    CLIENT = Slack::Notifier.new 'https://hooks.slack.com/services/placeholder' do
      defaults channel: "#general", username: "bot"
    end
  end
end