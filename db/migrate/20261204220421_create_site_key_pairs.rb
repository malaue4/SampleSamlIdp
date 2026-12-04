class CreateSiteKeyPairs < ActiveRecord::Migration[8.1]
  def change
    create_table :site_key_pairs do |t|
      t.belongs_to :site, null: false, foreign_key: true
      t.string :use, null: false, default: "signing"
      t.text :certificate, null: false
      t.text :private_key, null: false

      t.timestamps
    end
  end
end
