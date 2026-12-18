require "domain_helper"

RSpec.describe Access::UserPolicy do
  # Using a string instead of coupling to ActiveRecord; under domain_helper
  # Account isn't loaded so it acts as a plain double; in a full-suite
  # run RSpec also verifies Account really responds to #role.
  # String on purpose: constant would NameError under domain_helper.
  def policy_for(role) = described_class.new(instance_double("Account", role:)) # rubocop:disable RSpec/VerifiedDoubleReference

  # role x action -> allowed? The whole access matrix.
  {
    "admin"  => { index: true, create: true,  update: true },
    "viewer" => { index: true, create: false, update: false }
  }.each do |role, permissions|
    permissions.each do |action, allowed|
      it "#{allowed ? 'allows' : 'denies'} #{role} to #{action}" do
        expect(policy_for(role).allowed?(action)).to be(allowed)
      end
    end
  end

  it "accepts the role and action as symbols or strings" do
    expect(policy_for(:admin).allowed?("create")).to be(true)
  end

  describe "fails closed" do
    it "denies everything without an actor (not logged in)" do
      expect(%i[index create update].map { |action| described_class.new(nil).allowed?(action) }).to all(be(false))
    end

    it "denies an unknown role" do
      expect(policy_for("superuser").allowed?(:index)).to be(false)
    end

    it "denies an unknown action, even for admin" do
      expect(policy_for("admin").allowed?(:destroy)).to be(false)
    end
  end
end
