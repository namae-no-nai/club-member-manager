require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "safe_return_path accepts a local path" do
    assert_equal "/partners/5", safe_return_path("/partners/5", "/")
    assert_equal "/events/new?old_practice=true", safe_return_path("/events/new?old_practice=true", "/")
  end

  test "safe_return_path falls back for unsafe or blank values" do
    [ "javascript:alert(1)", "//evil.com", "/\\evil.com", "https://evil.com", "/ok\nbad", "", nil, [ "/a" ] ].each do |value|
      assert_equal "/fallback", safe_return_path(value, "/fallback"), "expected fallback for #{value.inspect}"
    end
  end
end
