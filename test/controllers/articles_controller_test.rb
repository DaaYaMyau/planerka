require "test_helper"

class ArticlesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @article = articles(:overtime)
  end

  test "гость видит список статей" do
    get articles_url
    assert_response :success
  end

  test "поиск по статьям без учёта регистра" do
    get articles_url, params: { q: "ИСПЫТАТЕЛЬНЫЙ" }

    assert_includes response.body, articles(:trial).title
    assert_not_includes response.body, articles(:overtime).title
  end

  test "если статей не нашлось — фраза и ссылка «Сбросить поиск»" do
    get articles_url, params: { q: "нет такого" }

    assert_includes response.body, "не нашлось"
    assert_includes response.body, "Сбросить поиск"
  end

  test "на странице «Разобраться» нет «Популярных ситуаций»" do
    get articles_url
    assert_not_includes response.body, "Популярные ситуации"
  end

  test "в меню «Разобраться» вместо «Юр. вопросы»" do
    get root_url

    assert_select ".O_HeaderNavigation a[href=?]", articles_path, text: /Разобраться/i
    assert_not_includes response.body, "Юр. вопросы"
  end

  test "статья открывается по slug" do
    get article_url(@article)

    assert_equal "/articles/pererabotki", article_path(@article)
    assert_response :success
  end

  test "просмотр считается на HTML странице, но отдельно от полезности" do
    assert_no_difference "Usefulness.count" do
      assert_difference -> { @article.reload.views_count }, 2 do
        2.times { get article_url(@article) }
      end
    end

    assert_no_difference -> { @article.reload.views_count } do
      get articles_url
      get article_url(@article, format: :json)
      head article_url(@article)
      get article_url(@article), headers: { "X-Sec-Purpose" => "prefetch" }
      get article_url("net-takoy-stati")
    end
  end

  test "гостя не пускают создавать статьи" do
    get new_article_url
    assert_redirected_to new_user_session_url
  end

  test "обычный пользователь не может создать статью" do
    sign_in users(:anna)

    assert_no_difference("Article.count") do
      post articles_url, params: { article: { title: "Новая", slug: "novaya", summary: "Кратко", body: "Текст" } }
    end
    assert_redirected_to root_url
  end

  test "админ создаёт статью" do
    sign_in users(:admin)

    assert_difference("Article.count") do
      post articles_url, params: { article: { title: "Новая", slug: "novaya", summary: "Кратко", body: "Текст" } }
    end
    assert_redirected_to article_url(Article.find_by(slug: "novaya"))
  end

  test "админ редактирует статью" do
    sign_in users(:admin)

    patch article_url(@article), params: { article: { title: "Переработки и закон" } }

    assert_redirected_to article_url(@article)
    assert_equal "Переработки и закон", @article.reload.title
  end

  test "админ управляет темами статьи через форму" do
    sign_in users(:admin)
    topic = tags(:salary)
    profession = tags(:design)
    get new_article_url
    assert_select "input[name='article[tag_ids][]'][value=?]", topic.id.to_s
    assert_select "input[name='article[tag_ids][]'][value=?]", profession.id.to_s, count: 0

    post articles_url, params: { article: { title: "Новая", slug: "tema-dlya-stati", tag_ids: [ "", topic.id, profession.id ] } }
    created = Article.find_by!(slug: "tema-dlya-stati")
    assert_equal [ topic ], created.tags.to_a

    created.tags << profession
    get edit_article_url(created)
    assert_select "input[name='article[tag_ids][]'][value=?][checked]", topic.id.to_s
    patch article_url(created), params: { article: { tag_ids: [ "" ] } }

    assert_redirected_to article_url(created)
    assert_equal [ profession ], created.reload.tags.to_a
  end

  test "админ удаляет статью" do
    sign_in users(:admin)

    assert_difference("Article.count", -1) do
      delete article_url(@article)
    end
    assert_redirected_to articles_url
  end
end
