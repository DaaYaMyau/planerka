require "test_helper"

class UsefulnessesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @story = stories(:published)
    @comment = comments(:boris_on_published)
    @article = articles(:overtime)
    @comment_url = story_comment_usefulness_url(@story, @comment)
    @article_url = article_usefulness_url(@article)
  end

  test "гость не может добавить или снять отметку" do
    [ @comment_url, @article_url ].each do |url|
      assert_no_difference "Usefulness.count" do
        post url
        assert_redirected_to new_user_session_url
        delete url
        assert_redirected_to new_user_session_url
      end
    end
  end

  test "у чужого комментария и статьи есть кнопка, а после отметки появляется отмена" do
    get story_url(@story)
    assert_select "form[action=?]", story_comment_usefulness_path(@story, @comment), count: 0

    sign_in users(:anna)
    {
      story_url(@story) => story_comment_usefulness_path(@story, @comment),
      article_url(@article) => article_usefulness_path(@article)
    }.each do |page, action|
      get page
      assert_select "form[action=?] button", action, text: "Полезно", count: 1

      post action
      follow_redirect!
      assert_select "form[action=?] input[name='_method'][value='delete']", action, count: 1
      assert_select "form[action=?] button", action, text: "Снять отметку «Полезно»", count: 1
    end
  end

  test "у собственного комментария кнопки нет" do
    sign_in users(:boris)
    get story_url(@story)
    assert_select "form[action=?]", story_comment_usefulness_path(@story, @comment), count: 0
  end

  test "отметки статьи и комментария добавляются и снимаются независимо и без дублей" do
    user = users(:anna)
    sign_in user

    author = @comment.user
    assert_difference "PaperclipTransaction.count", 2 do
      {
        @comment_url => [ @comment, story_url(@story, anchor: "comments") ],
        @article_url => [ @article, article_url(@article) ]
      }.each do |url, (material, redirect_url)|
        marks = user.usefulnesses.where(usefulable: material)
        assert_difference -> { marks.count }, 1 do
          2.times do
            post url, params: { user_id: users(:boris).id }
            assert_response :see_other
            assert_redirected_to redirect_url
          end
        end

        assert_equal (material == @comment ? 5 : 0), author.paperclip_transactions.sum(:amount)
        assert_equal (material == @comment ? 12 : 0), author.topic_reputations.sum(:score)

        assert_difference -> { marks.count }, -1 do
          2.times do
            delete url
            assert_response :see_other
            assert_redirected_to redirect_url
          end
        end
        assert_equal 0, author.paperclip_transactions.sum(:amount)
        assert_equal 0, author.topic_reputations.sum(:score)
      end
    end
    assert_equal 0, @article.reload.views_count
  end

  test "нельзя отметить свой комментарий, в том числе администратору" do
    sign_in users(:boris)
    assert_no_difference "Usefulness.count" do
      post @comment_url
    end
    assert_includes flash[:alert], "Нельзя отметить полезным собственный комментарий"

    admin = users(:admin)
    sign_in admin
    comment = @story.comments.create!(body: "Комментарий администратора", user: admin)
    assert_no_difference "Usefulness.count" do
      post story_comment_usefulness_url(@story, comment)
    end
    assert_includes flash[:alert], "Нельзя отметить полезным собственный комментарий"
  end

  test "снятие отметки не затрагивает отметки других пользователей" do
    other_mark = users(:boris).usefulnesses.create!(usefulable: @article)
    own_mark = users(:anna).usefulnesses.create!(usefulable: @article)
    sign_in users(:anna)

    delete @article_url, params: { user_id: users(:boris).id, id: other_mark.id }

    assert_not Usefulness.exists?(own_mark.id)
    assert Usefulness.exists?(other_mark.id)
  end

  test "нельзя изменить отметку у комментария под недоступной историей" do
    user = users(:vera)
    @story.update!(status: :pending)

    sign_in user
    assert_no_difference "Usefulness.count" do
      post @comment_url
    end
    assert_redirected_to root_url

    mark = user.usefulnesses.create!(usefulable: @comment)
    delete @comment_url
    assert_redirected_to root_url
    assert Usefulness.exists?(mark.id)
  end

  test "комментарий должен принадлежать истории из адреса" do
    sign_in users(:anna)

    assert_no_difference "Usefulness.count" do
      post story_comment_usefulness_url(stories(:anonymous), @comment)
      assert_response :not_found
    end
  end

  test "отметку для несуществующей статьи создать нельзя" do
    sign_in users(:anna)
    assert_no_difference "Usefulness.count" do
      post article_usefulness_url("nesushchestvuyushchaya-statya")
      assert_response :not_found
    end
  end
end
