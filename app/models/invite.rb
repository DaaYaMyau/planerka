class Invite < ApplicationRecord
  belongs_to :inviter, class_name: "User", optional: true
  belongs_to :invitee, class_name: "User", optional: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :inviter, presence: true, on: :create
  validates :email, presence: true, length: { maximum: 254 }, format: { with: Devise.email_regexp }
  validates :token_digest, :expires_at, presence: true
  validate :email_has_no_account, on: :create

  scope :active_at, ->(time) { where(accepted_at: nil, revoked_at: nil).where("expires_at > ?", time) }

  def self.issue(inviter:, email:)
    token = SecureRandom.urlsafe_base64(32)
    invite = create(inviter: inviter, email: email, token_digest: Digest::SHA256.hexdigest(token), expires_at: 7.days.from_now)
    [ invite, token ]
  end

  def self.find_by_token(token)
    return unless token.is_a?(String) && token.match?(/\A[A-Za-z0-9_-]{43}\z/)

    find_by(token_digest: Digest::SHA256.hexdigest(token))
  end

  def status
    return :accepted if accepted_at
    return :revoked if revoked_at
    return :expired if expires_at <= Time.current

    :active
  end

  def accept(user)
    self.class.transaction(requires_new: true) do
      now = Time.current
      claimed = self.class.active_at(now).where(id: id).update_all(accepted_at: now, updated_at: now)
      next false if claimed.zero?

      user.email = email
      user.save!
      update!(accepted_at: now, invitee: user)
      true
    end
  rescue ActiveRecord::RecordInvalid => error
    raise unless error.record.equal?(user)

    false
  end

  def revoke
    now = Time.current
    self.class.active_at(now).where(id: id).update_all(revoked_at: now, updated_at: now) == 1
  end

  private

  def email_has_no_account
    errors.add(:email, "уже используется в существующем аккаунте") if email.present? && User.exists?(email: email)
  end
end
