# frozen_string_literal: true

require "uri/s3"

Aws.config.update(stub_responses: true, region: "us-east-1", credentials: Aws::Credentials.new("id", "secret"))

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random
end
