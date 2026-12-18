class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    # Server-side sessions: logout deletes the row, which revokes the cookie
    # immediately (stateless tokens would stay valid until expired).
    create_table :sessions do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.string :ip_address
      t.string :user_agent
      t.datetime :expires_at, null: false
      t.timestamps
    end
  end
end
