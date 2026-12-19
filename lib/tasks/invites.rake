namespace :invites do
  desc "Подготовить обычный аккаунт для проверки приглашений в development или test"
  task prepare_test_user: :environment do
    abort "Команда доступна только в development или test" unless Rails.env.local?
    abort "Команда доступна только с локальной SQLite" unless %w[storage/development.sqlite3 storage/test.sqlite3].include?(User.connection_db_config.database)

    email = ENV.fetch("PLANERKA_TEST_EMAIL", "invite-check@example.test").strip.downcase
    password = ENV.fetch("PLANERKA_TEST_PASSWORD") { abort "Задайте PLANERKA_TEST_PASSWORD" }
    user = User.find_or_initialize_by(email: email)

    if user.persisted?
      abort "Укажите адрес обычного тестового пользователя и его текущий пароль" if user.is_admin? || !user.valid_password?(password)
    else
      user.update!(password: password, password_confirmation: password)
    end
    user.create_profile!(nickname: "invite_check_#{user.id}") unless user.profile
    puts "Обычный тестовый аккаунт готов."
  end
end
