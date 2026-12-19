require "test_helper"

class FeedDiscussionTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:anna)
    @story = stories(:published)
    @comment = comments(:boris_on_published)
  end

  test "в ленте первыми идут полезные комментарии, видны два" do
    users(:anna).usefulnesses.create!(usefulable: @comment)
    2.times { |i| @story.comments.create!(body: "Ответ #{i}", user: users(:vera)) }

    get root_url
    assert_select "#discussion_story_#{@story.id}" do
      assert_select ".M_FeedReply:first-child p", text: @comment.body
      assert_select ".M_FeedReply:not([hidden])", count: 2
      assert_select ".M_FeedReply[hidden]", count: 1
    end
  end

  test "отправка из ленты возвращает обсуждение с новым ответом сверху" do
    frame = "discussion_story_#{@story.id}"
    post story_comments_path(@story), params: { comment: { body: "Мой ответ" } }, headers: { "Turbo-Frame" => frame }

    assert_response :success
    assert_select "turbo-frame##{frame} .M_FeedReply:first-child p", text: "Мой ответ"
    assert_select ".M_FeedReply:first-child button.M_FeedUseful", count: 0
  end

  test "отметка и отмена обновляют только счётчик нужного комментария" do
    frame = "usefulness_comment_#{@comment.id}"
    url = story_comment_usefulness_path(@story, @comment)
    post url, headers: { "Turbo-Frame" => frame }
    assert_select "turbo-frame##{frame} button[aria-pressed=true] span", text: "1"

    delete url, headers: { "Turbo-Frame" => frame }
    assert_select "turbo-frame##{frame} button[aria-pressed=false] span", text: "0"
  end
end
