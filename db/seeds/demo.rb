# Повторяемый набор для демонстрации. Существующие истории мини-аппа и их данные не меняются.
return unless Rails.env.local?

module DemoSeeds
  def self.load_data
    User.transaction do
      editor = user("lena", "лена_редактор", "Собираю рабочие истории и помогаю разобраться с первыми вопросами о работе.")
      analyst = user("misha", "миша_аналитик", "Аналитик. Делюсь опытом переговоров о нагрузке и зарплате.", "аналитика")
      designer = user("dasha", "даша_дизайнер", "Дизайнер. Пишу о найме, обратной связи и тестовых заданиях.", "дизайн")

      overtime = Tag.topic.find_or_create_by!(name: "переработки")
      salary = Tag.topic.find_or_create_by!(name: "зарплата")
      assignment = Tag.topic.find_or_create_by!(name: "тестовое")
      article = article("demo-uchet-pererabotok", "Как подготовить разговор о переработках",
                        "Соберите даты, задачи и договорённости о времени работы. На встрече предложите один конкретный способ изменить нагрузку.",
                        [ overtime, salary ], 18)
      pay_article = article("demo-razgovor-o-zarplate", "Что уточнить перед разговором о зарплате",
                            "Попросите объяснить, из чего состоит выплата и в какие даты она приходит. Запишите договорённости после встречи.",
                            [ salary ], 9)
      article.usefulnesses.find_or_create_by!(user: designer)
      pay_article.usefulnesses.find_or_create_by!(user: editor)

      # Даты раньше существующих карточек, чтобы не вытеснять их из выдачи «последние 12».
      before_existing_cards = Story.published.minimum(:created_at) || Time.current
      first = story(editor, "После шести вечера задачи только начинаются",
                    "Третью неделю я остаюсь допоздна. Хочу поговорить с руководителем, но пока не знаю, какие примеры привести.",
                    [ overtime, salary ], before_existing_cards - 1.day)
      second = story(designer, "Как попросить письменное объяснение расчёта зарплаты?",
                     "За два месяца итоговая сумма отличалась от оговорённой. Хочу задать вопрос спокойно и по делу.",
                     [ salary ], before_existing_cards - 2.days, anonymous: true)
      third = story(editor, "На тестовое задание дали всего один вечер",
                    "Задание похоже на задачу реального клиента. Хочу предложить рекрутеру сократить объём и уточнить критерии.",
                    [ assignment ], before_existing_cards - 3.days)
      story(designer, "Испытательный срок прошёл, а обратной связи не было",
            "Хочу заранее подготовиться к разговору о результате испытательного срока.",
            [ salary ], before_existing_cards - 4.days, status: :pending)
      related = story(editor, "Как договориться об оплате работы по вечерам?",
                      "После месяца вечерних задач я собрала примеры и предложила обсудить оплату или перенос сроков.",
                      [ overtime, salary ], before_existing_cards - 5.days, linked_article: article)
      related.votes.find_or_create_by!(user: designer) { |vote| vote.verdict = :disputed }
      isolated_topic = Tag.topic.find_or_create_by!(name: "рабочие поездки")
      story(designer, "Кто согласовывает расходы на первую командировку?",
            "Впервые отправляют в другой город. Хочу заранее понять, с кем согласовать поездку и расходы.",
            [ isolated_topic ], before_existing_cards - 6.days)

      answer = first.comments.find_or_create_by!(user: analyst, body: "Я неделю записывал задачи и время. На встрече показал три примера и предложил переносить несрочные задачи на утро.")
      [ editor, designer ].each { |reader| answer.usefulnesses.find_or_create_by!(user: reader) }
      second.comments.find_or_create_by!(user: editor, body: "Какие части выплаты менялись? Это поможет точнее сформулировать вопрос.")
      third.comments.find_or_create_by!(user: designer, body: "У меня сработало предложение разобрать один экран вместо трёх прямо на встрече.")
      first.votes.find_or_create_by!(user: analyst) { |vote| vote.verdict = :abnormal }
      first.votes.find_or_create_by!(user: designer) { |vote| vote.verdict = :disputed }
      analyst.bookmarks.find_or_create_by!(story: second)
    end
  end

  def self.user(key, nickname, bio, profession = nil)
    account = User.find_or_create_by!(email: "demo-#{key}@example.test") do |record|
      record.password = ENV.fetch("PLANERKA_DEMO_PASSWORD", "testtest")
    end
    if account.previously_new_record?
      account.profile.update!(nickname: nickname, bio: bio, profession: Tag.profession.find_by(name: profession))
    end
    account
  end

  def self.article(slug, title, body, topics, views)
    Article.find_or_create_by!(slug: slug) do |record|
      record.assign_attributes(title: title, summary: body.split(". ").first, body: body, tags: topics, views_count: views)
    end
  end

  def self.story(author, title, body, topics, date, anonymous: false, status: :published, linked_article: nil)
    author.stories.find_or_create_by!(title: title) do |record|
      record.assign_attributes(body: body, tags: topics, created_at: date, anonymous: anonymous, status: status, article: linked_article)
    end
  end

  private_class_method :user, :article, :story
end

DemoSeeds.load_data
puts "Демонстрационные истории, профили, комментарии и полезность готовы."
