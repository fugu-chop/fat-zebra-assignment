class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :email_address, null: false
      t.string :password_digest, null: false
      t.string :role, null: false, default: "viewer"
      t.timestamps
    end

    add_index :accounts, :email_address, unique: true
    add_check_constraint :accounts, "role IN ('admin', 'viewer')", name: "accounts_role_check"
  end
end
