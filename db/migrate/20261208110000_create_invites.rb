class CreateInvites < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :can_issue_invites, :boolean, null: false, default: false

    create_table :invites do |t|
      t.references :inviter, foreign_key: { to_table: :users, on_delete: :nullify }
      t.references :invitee, foreign_key: { to_table: :users, on_delete: :nullify }, index: { unique: true }
      t.string :email, null: false
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :revoked_at
      t.timestamps

      t.index :token_digest, unique: true
      t.check_constraint "accepted_at IS NULL OR revoked_at IS NULL", name: "invites_accepted_or_revoked"
      t.check_constraint "invitee_id IS NULL OR accepted_at IS NOT NULL", name: "invites_invitee_requires_acceptance"
    end
  end
end
