require "test_helper"

class ReflectionCardsTest < ActionDispatch::IntegrationTest
  test "публичные карточки передают голоса и ссылки без изменения голосов сайта" do
    with_article = stories(:published)
    without_article = stories(:anonymous)
    ids = [ without_article.id, stories(:pending).id, with_article.id ].join(",")
    assert_no_difference "Vote.count" do
      get api_v1_reflection_cards_path, params: { ids: ids }
      assert_response :success
    end

    plain, linked = response.parsed_body.fetch("cards")
    assert_equal without_article.id, plain.fetch("id")
    assert_nil plain.fetch("article_url")
    assert_nil plain.fetch("article_title")
    assert_equal with_article.id, linked.fetch("id")
    assert_equal story_url(with_article), linked.fetch("story_url")
    assert_equal story_url(with_article, anchor: "comments"), linked.fetch("comments_url")
    assert_equal article_url(with_article.article), linked.fetch("article_url")
    assert_equal with_article.votes.count, linked.fetch("community").fetch("total")
    assert_equal 2, response.parsed_body.fetch("cards").size
  end
end
