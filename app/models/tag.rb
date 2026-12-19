class Tag < ApplicationRecord
  enum :kind, { profession: 0, topic: 1, stage: 2 }

  KIND_LABELS = { "profession" => "Профессия", "topic" => "Тема", "stage" => "Этап" }.freeze
  COLORS = %w[pink yellow green orange blue violet].freeze
  COLOR_LABELS = { "pink" => "Розовый", "yellow" => "Жёлтый", "green" => "Зелёный",
                   "orange" => "Оранжевый", "blue" => "Голубой", "violet" => "Фиолетовый" }.freeze

  has_many :story_tags, dependent: :destroy
  has_many :stories, through: :story_tags
  has_many :article_tags, dependent: :destroy
  has_many :articles, through: :article_tags
  has_many :topic_reputations, dependent: :destroy
  has_many :profiles, foreign_key: :profession_id, dependent: :nullify

  validate :reputation_tag_must_remain_topic
  after_update :refresh_story_reputation, if: :saved_change_to_kind?

  validates :name, presence: { message: "Укажите название тега" },
                   uniqueness: { scope: :kind, message: "Такой тег уже есть" }
  validates :color, inclusion: { in: COLORS, message: "Выберите цвет из списка" }, allow_blank: true

  private

  def refresh_story_reputation
    UsefulnessRewards.recalculate_for_stories(story_tags.distinct.pluck(:story_id))
  end

  def reputation_tag_must_remain_topic
    return unless will_save_change_to_kind? && !topic? && topic_reputations.exists?

    errors.add(:kind, "Нельзя изменить тип тега, связанного с тематической репутацией")
  end
end
