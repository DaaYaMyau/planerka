require "test_helper"

class ArticleTagTest < ActiveSupport::TestCase
  test "статья связана с тегами через общую запись" do
    article = articles(:overtime)
    tag = tags(:salary)
    article.tags << tag
    assert_includes article.tags, tag
    assert_includes tag.articles, article
  end

  test "обязательны статья и тег, повторную пару запрещают модель и база" do
    attributes = { article: articles(:overtime), tag: tags(:salary) }
    assert_not ArticleTag.new(article: articles(:overtime)).valid?
    assert_not ArticleTag.new(tag: tags(:salary)).valid?
    ArticleTag.create!(attributes)
    duplicate = ArticleTag.new(attributes)
    assert_not duplicate.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
    assert_raises(ActiveRecord::InvalidForeignKey) do
      ArticleTag.new(article_id: -1, tag: tags(:salary)).save!(validate: false)
    end
  end

  test "удаление статьи или тега удаляет связи, но сохраняет другую сторону" do
    first = ArticleTag.create!(article: articles(:overtime), tag: tags(:salary))
    articles(:overtime).destroy!
    assert_not ArticleTag.exists?(first.id)
    assert Tag.exists?(tags(:salary).id)
    assert_nil stories(:published).reload.article_id

    second = ArticleTag.create!(article: articles(:trial), tag: tags(:salary))
    tags(:salary).destroy!
    assert_not ArticleTag.exists?(second.id)
    assert Article.exists?(articles(:trial).id)
  end
end
