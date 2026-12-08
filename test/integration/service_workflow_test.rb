require "test_helper"

class ServiceWorkflowTest < ActionDispatch::IntegrationTest
  test "приглашённый автор задаёт вопрос, получает совет и отмечает его полезным" do
    admin = users(:admin)
    helper = users(:boris)
    topic = tags(:salary)
    article = articles(:overtime)
    article.tags << topic
    users(:anna).usefulnesses.create!(usefulable: comments(:boris_on_published))
    invite, token = Invite.issue(inviter: admin, email: "work-question@example.test")
    password = SecureRandom.hex(16)
    baseline = helper.paperclip_transactions.sum(:amount)

    post accept_invite_path, params: { token: token, user: { password: password, password_confirmation: password } }
    assert_redirected_to root_path
    author = invite.reload.invitee
    post stories_path, params: { story: { title: "Как обсудить расчёт зарплаты?", body: "Ищу практический совет.", tag_ids: [ topic.id ] } }
    question = author.stories.find_by!(title: "Как обсудить расчёт зарплаты?")
    assert question.pending?
    sign_out author

    sign_in admin
    patch story_path(question), params: { story: { status: "published" } }
    assert question.reload.published?
    sign_out admin

    sign_in helper
    get profile_path
    assert_select "section[aria-labelledby='stories-to-help-heading'] a[href=?]", story_path(question)
    get story_path(question)
    assert_select "section[aria-labelledby='story-recommendations-heading'] a[href=?]", story_path(stories(:published))
    assert_select "section[aria-labelledby='article-recommendations-heading'] a[href=?]", article_path(article)
    assert_includes response.body, "Пока никто не прокомментировал"
    assert_difference -> { article.reload.views_count }, 1 do
      get article_path(article)
    end
    post story_comments_path(question), params: { comment: { body: "Запросите расчёт и зафиксируйте договорённость письменно." } }
    answer = question.comments.find_by!(user: helper)
    mark_path = story_comment_usefulness_path(question, answer)
    assert_no_difference "Usefulness.count" do
      post mark_path
    end
    sign_out helper

    sign_in author
    post mark_path
    assert_equal baseline + 5, helper.paperclip_transactions.sum(:amount)
    assert_equal 24, helper.topic_reputations.find_by!(tag: topic).score
    delete mark_path
    assert_equal baseline, helper.paperclip_transactions.sum(:amount)
    assert_equal 12, helper.topic_reputations.find_by!(tag: topic).score
  end

  test "польза комментария меняет профиль, рекомендации и ленту, отмена возвращает их обратно" do
    story = stories(:published)
    comment = comments(:boris_on_published)
    reader = users(:anna)
    author = users(:boris)
    other_story = users(:vera).stories.create!(title: "Вопрос о зарплате", body: "Текст", status: :published,
                                              tags: [ tags(:salary) ], created_at: 1.hour.ago, votes_count: 10)

    sign_in reader
    mark_path = story_comment_usefulness_path(story, comment)
    get story_url(story)
    assert_select "form[action=?] button", mark_path, text: "Полезно", count: 1
    post mark_path

    get root_url(sort: "popular")
    assert_operator response.body.index(story.title), :<, response.body.index(other_story.title)
    sign_out reader

    sign_in author
    get profile_url
    assert_select "section[aria-labelledby='profile-contribution-heading'] strong", text: "5"
    assert_select "section[aria-labelledby='stories-to-help-heading'] a[href=?]", story_path(other_story), count: 1
    sign_out author

    sign_in reader
    delete mark_path
    get root_url(sort: "popular")
    assert_operator response.body.index(other_story.title), :<, response.body.index(story.title)
    sign_out reader

    sign_in author
    get profile_url
    assert_select "section[aria-labelledby='profile-contribution-heading'] strong", text: "0"
    assert_select "section[aria-labelledby='stories-to-help-heading'] a", count: 0
    assert_select "section[aria-labelledby='stories-to-help-heading'] p", text: /когда у вас будет тематическая репутация/
  end
end
