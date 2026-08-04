require "test_helper"

class LowOpsS3ConfigTest < ActiveSupport::TestCase
  test "parses bucket only" do
    parts = LowOps::S3Config.parse_bucket_config("my-bucket")
    assert_equal "my-bucket", parts[:bucket]
    assert_equal "", parts[:prefix]
  end

  test "parses bucket with prefix containing slashes" do
    parts = LowOps::S3Config.parse_bucket_config("apps-cinaq-dev-bucket/rails-app-dev/avatars")
    assert_equal "apps-cinaq-dev-bucket", parts[:bucket]
    assert_equal "rails-app-dev/avatars", parts[:prefix]
  end

  test "normalizes endpoint without scheme" do
    assert_equal "https://s3.example.com", LowOps::S3Config.normalize_endpoint("s3.example.com/")
  end
end
