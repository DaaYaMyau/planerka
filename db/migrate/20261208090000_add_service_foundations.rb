class AddServiceFoundations < ActiveRecord::Migration[8.1]
  def change
    create_table :usefulnesses do |t|
      t.references :user, null: false, foreign_key: true
      t.references :usefulable, polymorphic: true, null: false
      t.timestamps

      t.index [ :user_id, :usefulable_type, :usefulable_id ], unique: true
      t.check_constraint "usefulable_type IN ('Comment', 'Article')", name: "usefulnesses_supported_type"
    end

    create_table :topic_reputations do |t|
      t.references :user, null: false, foreign_key: true
      t.references :tag, null: false, foreign_key: true
      t.integer :score, null: false, default: 0
      t.timestamps

      t.index [ :user_id, :tag_id ], unique: true
    end

    create_table :paperclip_transactions do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :amount, null: false
      t.string :reason, null: false
      t.string :source_key, null: false
      t.timestamps

      t.index [ :user_id, :source_key ], unique: true
      t.check_constraint "amount != 0", name: "paperclip_transactions_nonzero_amount"
      t.check_constraint "length(trim(reason)) > 0", name: "paperclip_transactions_reason_present"
      t.check_constraint "length(trim(source_key)) > 0", name: "paperclip_transactions_source_key_present"
    end

    create_table :article_tags do |t|
      t.references :article, null: false, foreign_key: true
      t.references :tag, null: false, foreign_key: true
      t.timestamps

      t.index [ :article_id, :tag_id ], unique: true
    end

    add_column :articles, :views_count, :integer, null: false, default: 0
    add_check_constraint :articles, "views_count >= 0", name: "articles_nonnegative_views_count"
  end
end
