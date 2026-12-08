require "test_helper"

class ProfilesControllerTest < ActionDispatch::IntegrationTest
  test "на страницах входа и восстановления пароля есть главный заголовок" do
    [ new_user_session_url, new_user_password_url ].each do |url|
      get url
      assert_select "h1", minimum: 1
    end

    sign_in users(:boris)
    get edit_user_registration_url
    assert_select "h1", "Почта и пароль"
  end

  test "гостя отправляют на вход" do
    get profile_url
    assert_redirected_to new_user_session_url

    get edit_profile_url
    assert_redirected_to new_user_session_url
  end

  test "пользователь видит свой профиль и сохранённое" do
    sign_in users(:boris)

    get profile_url

    assert_response :success
    assert_includes response.body, profiles(:boris).nickname
    assert_includes response.body, stories(:published).title
  end

  test "моя активность: голоса с вариантом и комментарии" do
    sign_in users(:boris)

    get profile_url
    assert_includes response.body, "Моя активность"
    assert_includes response.body, "Не норм"
    assert_includes response.body, comments(:boris_on_published).body
  end

  test "у админа в профиле нет «Моей активности»" do
    sign_in users(:admin)

    get profile_url
    assert_includes response.body, "На модерации"
    assert_not_includes response.body, "Моя активность"
  end

  test "подбор по репутации показывает до трёх опубликованных чужих историй с меньшим числом полезных ответов" do
    reader = users(:boris)
    owner = users(:anna)
    topic = tags(:salary)
    users(:vera).usefulnesses.create!(usefulable: comments(:boris_on_published))
    one_answer = stories(:published)
    users(:anna).usefulnesses.create!(usefulable: comments(:boris_on_published))
    no_answers = owner.stories.create!(title: "Мало ответов", body: "Текст", status: :published,
                                      tags: [ topic ], anonymous: true, created_at: 1.day.ago)
    two_answers = owner.stories.create!(title: "Два полезных ответа", body: "Текст", status: :published,
                                       tags: [ topic ], created_at: 2.days.ago)
    2.times do
      comment = two_answers.comments.create!(body: "Полезный ответ", user: users(:vera))
      reader.usefulnesses.create!(usefulable: comment)
    end
    owner.stories.create!(title: "Больше полезных ответов", body: "Текст", status: :published, tags: [ topic ]).tap do |story|
      3.times { reader.usefulnesses.create!(usefulable: story.comments.create!(body: "Совет", user: owner)) }
    end
    stories(:pending).tags << topic
    stories(:anonymous).tags << topic
    owner.stories.create!(title: "Другая тема", body: "Текст", status: :published, tags: [ tags(:trial) ])
    one_answer.update!(created_at: 3.days.ago)
    sign_in reader

    get profile_url

    assert_select "section[aria-labelledby='stories-to-help-heading'] a", count: 3 do |links|
      assert_equal [ no_answers, one_answer, two_answers ].map { |story| story_path(story) },
                   links.map { |link| link["href"] }
      assert_equal [ no_answers, one_answer, two_answers ].map(&:title), links.map(&:text)
    end
  end

  test "профиль объясняет пустой подбор пользователю без репутации" do
    users(:vera).usefulnesses.create!(usefulable: comments(:boris_on_published))
    sign_in users(:anna)

    get profile_url

    assert_select "section[aria-labelledby='stories-to-help-heading'] a", count: 0
    assert_select "section[aria-labelledby='stories-to-help-heading'] p", text: /когда у вас будет тематическая репутация/
  end

  test "админ видит только свои скрепки и репутацию рядом с модерацией" do
    admin = users(:admin)
    story = stories(:published)
    comment = story.comments.create!(user: admin, body: "Комментарий администратора")
    users(:anna).usefulnesses.create!(usefulable: comment)
    [ users(:anna), users(:vera) ].each do |user|
      user.usefulnesses.create!(usefulable: comments(:boris_on_published))
    end
    sign_in admin

    get profile_url

    assert_includes response.body, "На модерации"
    assert_select "section[aria-labelledby='profile-contribution-heading']" do
      assert_select "strong", text: "5", count: 1
      assert_select "li", text: /зарплата\s*12/, count: 1
      assert_select "li", text: /24/, count: 0
    end
    assert_select "section[aria-labelledby='stories-to-help-heading'] a[href=?]", story_path(story), count: 1
  end

  test "пользователь меняет ник, грейд и профессию" do
    sign_in users(:boris)

    patch profile_url, params: { profile: { nickname: "борис_мидл", grade: "middle", profession_id: tags(:design).id } }

    assert_redirected_to profile_url
    profile = profiles(:boris).reload
    assert_equal "борис_мидл", profile.nickname
    assert profile.middle?
    assert_equal tags(:design), profile.profession
  end

  test "чужой ник занять нельзя" do
    sign_in users(:boris)

    patch profile_url, params: { profile: { nickname: profiles(:anna).nickname } }

    assert_response :unprocessable_content
    assert_includes response.body, "Этот ник уже занят"
  end

  test "подменить владельца профиля нельзя" do
    sign_in users(:boris)

    patch profile_url, params: { profile: { nickname: "новый_ник", user_id: users(:anna).id } }

    assert_equal users(:boris), profiles(:boris).reload.user
  end

  test "аватар загружается и удаляется" do
    sign_in users(:boris)

    patch profile_url, params: { profile: { avatar: fixture_file_upload("avatar.png", "image/png") } }
    avatar = profiles(:boris).reload.avatar
    assert avatar.present?
    assert_match(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\.png\z/, avatar.file.filename)
    assert File.exist?(avatar.path)

    patch profile_url, params: { profile: { remove_avatar: "1" } }
    assert_not profiles(:boris).reload.avatar.present?
    assert_not File.exist?(avatar.path)
  end

  test "вместо аватара нельзя загрузить текст" do
    sign_in users(:boris)

    patch profile_url, params: { profile: { avatar: fixture_file_upload("not_image.png", "image/png") } }

    assert_response :unprocessable_content
    assert_includes response.body, "Аватар должен быть картинкой"
  end
end
