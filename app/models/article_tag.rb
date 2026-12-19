class ArticleTag < ApplicationRecord
  belongs_to :article
  belongs_to :tag

  validates :tag_id, uniqueness: { scope: :article_id, message: "Этот тег уже добавлен к статье" }
end
