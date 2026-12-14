# A controller concern must work when included on its own, not only because
# BaseController happens to include its dependencies too.
RSpec.shared_examples "a self-contained controller concern" do
  it "brings the error rendering and logging it calls" do
    concern = described_class
    controller = Class.new(ActionController::API) { include concern }

    expect(controller.private_method_defined?(:render_error)).to be(true)
    expect(controller.private_method_defined?(:log_event)).to be(true)
  end
end
