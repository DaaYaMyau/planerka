class TopicReputation < ApplicationRecord
  belongs_to :user
  belongs_to :tag

  validates :user_id, uniqueness: { scope: :tag_id, message: "Репутация по этой теме уже существует" }
  validates :score, numericality: { only_integer: true, message: "Укажите целое число" }
  validate :tag_must_be_topic

  private

  def tag_must_be_topic
    return if tag.nil? || tag.topic?

    errors.add(:tag, "Репутация может относиться только к тематическому тегу")
  end
end
