class Article < ApplicationRecord
  has_many :stories, dependent: :nullify
  has_many :article_tags, dependent: :destroy
  has_many :tags, through: :article_tags
  has_many :usefulnesses, as: :usefulable, dependent: :destroy

  validates :views_count, numericality: { only_integer: true, greater_than_or_equal_to: 0, message: "Число просмотров должно быть целым и неотрицательным" }

  scope :search, lambda { |query|
    next all if query.blank?

    text = query.strip.downcase
    ids = select(:id, :title, :summary, :body).select { |article| "#{article.title} #{article.summary} #{article.body}".downcase.include?(text) }.map(&:id)
    where(id: ids)
  }

  validates :title, presence: { message: "Напишите заголовок" }
  validates :slug, presence: { message: "Укажите адрес (slug)" }, uniqueness: { message: "Такой адрес уже занят" }

  def self.recommended_for(story)
    topic_ids = story.tags.topic.select(:id)

    joins(:article_tags).where(article_tags: { tag_id: topic_ids })
      .left_joins(:usefulnesses).group(:id)
      .reorder(Arel.sql("COUNT(DISTINCT article_tags.tag_id) DESC, COUNT(DISTINCT usefulnesses.id) DESC"), :id)
      .limit(3)
  end

  def to_param
    slug
  end
end
