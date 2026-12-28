# frozen_string_literal: true

require "securerandom"

RSpec.describe URI::S3 do
  let(:bucket) { "bucket-#{SecureRandom.hex(4)}" }
  let(:head_bucket_calls) { [] }

  before do
    Aws.config[:s3] = {
      stub_responses: {
        head_bucket: lambda {|context|
          head_bucket_calls << context.params[:bucket]
          { bucket_region: "eu-west-2" }
        }
      }
    }
  end

  after { Aws.config.delete(:s3) }

  it "looks a bucket's region up once, however many URIs name it" do
    3.times {|i| URI("s3://#{bucket}/key-#{i}").s3_object }

    expect(head_bucket_calls).to eq [bucket]
  end

  it "looks each bucket's region up separately" do
    URI("s3://#{bucket}/key").s3_object
    URI("s3://#{bucket}-other/key").s3_object

    expect(head_bucket_calls).to eq [bucket, "#{bucket}-other"]
  end

  it "builds the object in the bucket's own region" do
    expect(URI("s3://#{bucket}/key").s3_object.client.config.region).to eq "eu-west-2"
  end

  it "skips the lookup when the caller names the region" do
    URI("s3://#{bucket}/key").s3_object(region: "us-east-1")

    expect(head_bucket_calls).to be_empty
  end

  context "when the first lookup fails" do
    subject { URI("s3://#{bucket}/key").s3_object }

    before do
      Aws.config[:s3] = {
        stub_responses: {
          head_bucket: lambda {|context|
            head_bucket_calls << context.params[:bucket]
            head_bucket_calls.one? ? "NotFound" : { bucket_region: "eu-west-2" }
          }
        }
      }
    end

    it "looks the region up again on the next call" do
      expect { subject }.to raise_error(Aws::S3::Errors::NotFound)
      subject

      expect(head_bucket_calls).to eq [bucket, bucket]
    end
  end
end
