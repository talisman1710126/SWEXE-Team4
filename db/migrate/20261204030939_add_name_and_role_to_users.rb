class AddNameAndRoleToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string
    # 0: 観光客（tourist） 1: 管理者（admin）。新規登録した人は必ず観光客になる
    add_column :users, :role, :integer, null: false, default: 0
  end
end
