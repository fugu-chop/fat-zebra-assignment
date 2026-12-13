class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :first_name, limit: 100, null: false
      t.string :last_name, limit: 100, null: false
      t.date :date_of_birth, null: false
      t.timestamps
    end

    # Matches People::Repository#list ordering.
    add_index :users, "lower(last_name), lower(first_name), id", name: "index_users_on_lower_names"
  end
end
