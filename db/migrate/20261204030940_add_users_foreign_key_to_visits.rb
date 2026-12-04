class AddUsersForeignKeyToVisits < ActiveRecord::Migration[8.1]
  def up
    # これまで User がなかったので、存在しない user_id を持つ Visit（仮データ）があると
    # 外部キーを張れない。開発中の仮データなので削除する
    execute "DELETE FROM visits WHERE user_id NOT IN (SELECT id FROM users)"
    add_foreign_key :visits, :users
  end

  def down
    remove_foreign_key :visits, :users
  end
end
