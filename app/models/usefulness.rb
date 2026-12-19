class Usefulness < ApplicationRecord
  belongs_to :user
  belongs_to :usefulable, polymorphic: true

  validates :usefulable_type, inclusion: { in: %w[Comment Article], message: "Можно отметить только комментарий или статью" }
  validates :user_id, uniqueness: { scope: [ :usefulable_type, :usefulable_id ], message: "Вы уже отметили этот материал полезным" }
  validate :comment_must_belong_to_another_user
  after_create :grant_comment_rewards, if: :comment_mark?
  after_destroy :reverse_comment_rewards, if: :comment_mark?

  private

  def comment_must_belong_to_another_user
    return unless comment_mark? && user.present? && usefulable&.user == user

    errors.add(:usefulable, "Нельзя отметить полезным собственный комментарий")
  end

  def comment_mark?
    usefulable_type == "Comment"
  end

  def grant_comment_rewards
    UsefulnessRewards.grant(self)
  end

  def reverse_comment_rewards
    UsefulnessRewards.reverse(self)
  end
end
