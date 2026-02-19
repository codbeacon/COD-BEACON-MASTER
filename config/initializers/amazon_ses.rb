# ActionMailer::Base.add_delivery_method :ses, AWS::SES::Base,
#   access_key_id: ENV['AMAZON_ACCESS_KEY'],
#   secret_access_key: ENV['AMAZON_SECRET_KEY'],
#   server: 'email.us-west-2.amazonaws.com',
#   message_id_domain: 'us-west-2.amazonses.com',
#   signature_version: 4

# https://github.com/drewblas/aws-ses/issues/78#issuecomment-811270479
if ENV['AWS_ACCESS_KEY'].present? && ENV['AWS_SECRET_KEY'].present?
  creds = Aws::Credentials.new(
    ENV['AWS_ACCESS_KEY'],
    ENV['AWS_SECRET_KEY'],
  )

  Aws::Rails.add_action_mailer_delivery_method(
    :ses,
    credentials: creds,
    region: ENV.fetch('AWS_SES_REGION', 'ap-south-1')
  )
end