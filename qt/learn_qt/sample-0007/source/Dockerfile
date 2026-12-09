
## Задать образ, используемый как основа на последующих этапах сборки
ARG BASE=alpine:3.24.4

## Подготовить окружение для сборки приложения
##
## На этом этапе устанавливаются инструменты и зависимости сборки.
## Этап `build` получает это окружение через `FROM install`.
FROM ${BASE} AS install

  ## Установить базовые инструменты, заголовочные файлы и библиотеки,
  ## необходимые для сборки
  RUN apk add build-base

  ## Установить Clang — выбранную реализацию C++
  RUN apk add clang

  ## Установить CMake — систему управления сборкой
  RUN apk add cmake

  ## Установить LLD — компоновщик LLVM с поддержкой LTO
  ##
  ## Релизная сборка использует LTO — Link-Time Optimization и передаёт
  ## на компоновку код в промежуточном представлении LLVM. LLD умеет его
  ## обрабатывать. Использование LLD явно задано при конфигурировании проекта
  ## через CMake.
  RUN apk add lld

  ## Установить Ninja — систему сборки
  RUN apk add ninja

  ## Установить базовые модули Qt, в том числе Core и Gui, используемые приложением
  RUN apk add qt6-qtbase-dev

  ## Установить модули Qt Qml и Qt Quick, используемые для разработки
  ## графического пользовательского интерфейса приложения
  RUN apk add qt6-qtdeclarative-dev

## Собрать приложение в окружении, подготовленном на этапе `install`
##
## На этом этапе копируются исходники и выполняется релизная сборка.
## Готовый исполняемый файл будет перенесён в этап `run`.
FROM install AS build

  ## Задать рабочий каталог для всех последующих инструкци
  WORKDIR /build/source

  ## Копировать указанный каталог контекста сборки (`source`) в указанный
  ## каталог образа (`.`)
  COPY source/ .

  ## Сгенерировать файлы сборки для заданного пресета
  RUN cmake --preset release

  ## Осуществить сборку указанного пресета
  RUN cmake --build --preset release

##
## Собрать и установить AnyRPC и Spix для тестовой сборки `sample-0007`
##
## В этап `test` переносится только каталог установки с библиотеками,
## заголовками и конфигурацией CMake. Исходники и промежуточные файлы
## сборки AnyRPC и Spix остаются в этом этапе.
##
FROM install AS build-test-dependencies

  ## Задать ревизию AnyRPC, под которую подготовлен локальный патч
  ARG ANYRPC_REVISION=b1949b3d40849229055ae75cf5334b9d08579502

  ## Задать ревизию Spix, под которую подготовлен локальный патч
  ARG SPIX_REVISION=57cf7105e1250b999104d6439df7f449ba1afe93

  ## Задать адрес репозитория AnyRPC для загрузки исходников
  ARG ANYRPC_REPO=https://github.com/sgieseking/anyrpc.git

  ## Задать адрес репозитория Spix для загрузки исходников
  ARG SPIX_REPO=https://github.com/faaxm/spix.git

  ## Установить Git для загрузки исходников зависимостей Spix и AnyRPC
  RUN apk add git

  ##
  ## Создать пользователя `tester` для сборки AnyRPC и Spix с обычными правами
  ##
  ## В домашнем каталоге `/home/tester` будут размещаться исходники,
  ## файлы сборки и установленные библиотеки. Опция `--disabled-password`
  ## (`-D`) отключает вход по паролю.
  ##
  RUN adduser --disabled-password tester

  ## Выполнять последующие команды от указанного пользователя
  USER tester

  ## Задать рабочий каталог для размещения `vendor/` в домашнем каталоге пользователя `tester`
  WORKDIR /home/tester

  ##
  ## Скопировать в образ патчи для AnyRPC и Spix
  ##
  ## При копировании Docker создаёт каталог `vendor`. Опция
  ## `--chown=tester:tester` назначает `tester` его владельцем, чтобы он
  ## мог создать `vendor/source` для клонирования AnyRPC и Spix.
  ##
  COPY --chown=tester:tester vendor/patches/ vendor/patches/

  ## Скопировать пресеты CMake для сборки и установки AnyRPC и Spix
  COPY vendor/presets/ vendor/presets/

  ##
  ## Клонировать репозиторий AnyRPC
  ##
  ## `--revision` сразу выписывает файлы указанного коммита. Это позволяет
  ## при каждой сборке применять патч к одной и той же версии исходников.
  ##
  ## При самом первом клонировании AnyRPC для `sample-0007` этот коммит был
  ## вершиной ветки `master`. Именно эта версия является целевой для патча AnyRPC.
  ##
  RUN git clone --revision=${ANYRPC_REVISION} ${ANYRPC_REPO} vendor/source/anyrpc

  ##
  ## Применить локальный патч AnyRPC
  ##
  ## Патч добавляет файл конфигурации пакета `AnyRPCConfig.cmake`. Этот файл
  ## объявляет цель `AnyRPC::anyrpc` с путями к библиотеке и заголовкам, чтобы
  ## CMake мог подключить установленный AnyRPC в команду компоновки при сборке
  ## Spix и `sample-0007`.
  ##
  RUN git -C vendor/source/anyrpc apply ../../patches/anyrpc-local-support.patch

  ## Поместить `CMakePresets.json` в корень исходников AnyRPC, где его ищет CMake
  RUN cp vendor/presets/anyrpc/CMakePresets.json vendor/source/anyrpc/CMakePresets.json

  ## Задать каталог исходников AnyRPC рабочим для команд CMake
  WORKDIR /home/tester/vendor/source/anyrpc

  ## Сгенерировать файлы сборки Ninja для AnyRPC по пресету `default`
  RUN cmake --preset default

  ## Собрать разделяемую библиотеку AnyRPC по пресету `default`
  RUN cmake --build --preset default

  ## Установить AnyRPC в `/home/tester/vendor/install` для последующей сборки Spix
  RUN cmake --build --preset install

  ## Вернуться в `/home/tester` для подготовки исходников Spix
  WORKDIR /home/tester

  ##
  ## Клонировать репозиторий Spix
  ##
  ## `--revision` выписывает файлы указанного коммита, а не того, что будет
  ## вершиной ветки по умолчанию на момент, когда будет выполняться команда
  ## клонирования. Это позволит при каждой сборке применять патч к одной
  ## и той же версии исходников и таким образом устранить возможные проблемы
  ## несовместимости.
  ##
  RUN git clone --revision=${SPIX_REVISION} ${SPIX_REPO} vendor/source/spix

  ##
  ## Применить локальный патч Spix
  ##
  ## Патч вносит следующие изменения:
  ##
  ## + Обновляет вызовы конструкторов `QMouseEvent`, `QDragEnterEvent`
  ##   и `QDragMoveEvent` и методов преобразования `QVariant`, чтобы убрать
  ##   предупреждения об устаревшем API при сборке с Qt 6.
  ##
  ## + Добавляет RPC-команды `mousePress`, `mouseRelease`, `keyPress`
  ##   и `keyRelease`, чтобы сценарии Cucumber могли выдерживать паузу
  ##   между нажатием и отпусканием.
  ##
  ## + Добавляет модульные тесты Spix для новых команд ввода и описывает
  ##   эти команды в `docs/rpc-api.md`.
  ##
  RUN git -C vendor/source/spix apply ../../patches/spix-local-support.patch

  ## Поместить `CMakePresets.json` в корень исходников Spix, где его ищет CMake
  RUN cp vendor/presets/spix/CMakePresets.json vendor/source/spix/CMakePresets.json

  ## Задать каталог исходников Spix рабочим для команд CMake
  WORKDIR /home/tester/vendor/source/spix

  ## Сгенерировать файлы сборки Ninja для Spix по пресету `default`
  RUN cmake --preset default

  ## По указанному пресету собрать библиотеки Spix: ядро и адаптер для интерфейсов на Qt Quick
  RUN cmake --build --preset default

  ##
  ## Установить Spix в `/home/tester/vendor/install` для сборки исполняемого
  ## файла приложения sample-0007 со встроенным сервером Spix
  ##
  ## Этот сервер позволяет сценариям Cucumber управлять интерфейсом приложения
  ## через XML-RPC.
  ##
  RUN cmake --build --preset install

## Подготовить образ для сборки и запуска тестов
##
## Наследование от `install` позволяет использовать для тестовой сборки
## те же инструменты и пакеты Qt, что и для релизной. Дополнительные
## зависимости для тестов устанавливаются на этом этапе.
FROM install AS test

  ## Установить `xvfb-run` для запуска Cucumber с виртуальным экраном внутри
  ## контейнера
  RUN apk add xvfb-run

  ## Установить Ruby для запуска интеграционных сценариев Cucumber
  RUN apk add ruby

  ## Установить заголовочные файлы Ruby для сборки расширения гема `bigdecimal` на C
  RUN apk add ruby-dev

  ##
  ## Создать пользователя `tester` для сборки приложения и запуска тестов
  ##
  ## В домашнем каталоге `/home/tester` будут размещаться исходники и файлы
  ## сборки. Опция `--disabled-password` (`-D`) создаёт учётную запись без
  ## задания пароля.
  ##
  RUN adduser --disabled-password tester

  ## Задать каталог установки гемов
  ENV GEM_HOME=/home/tester/.gem

  ## Добавить каталог команд гемов в `PATH`, чтобы оболочка находила `bundle`
  ENV PATH="${GEM_HOME}/bin:${PATH}"

  ## Выполнять последующие команды от указанного пользователя
  USER tester

  ##
  ## Установить Bundler заданной версии для управления зависимостями кода Ruby
  ##
  ## Фиксированная версия необходима для стабильной беспроблемной сборки. При
  ## необходимости версия может быть изменена при условии, что на ней
  ## не возникает проблем.
  ##
  RUN gem install bundler --version 4.0.20 --no-document

  ##
  ## Перенести установленные AnyRPC и Spix из этапа `build-test-dependencies`
  ##
  ## Пресет `test` указывает CMake искать зависимости в `../vendor/install`
  ## относительно каталога исходников. Здесь CMake найдёт конфигурации
  ## пакетов, необходимые для сборки `sample-0007` с поддержкой Spix.
  ##
  COPY --from=build-test-dependencies /home/tester/vendor/install/ /home/tester/vendor/install/

  ## Задать рабочий каталог для исходников и команд CMake проекта `sample-0007`
  WORKDIR /home/tester/source

  ##
  ## Скопировать исходники проекта и файлы CMake для тестовой сборки
  ##
  ## `--chown=tester:tester` назначает `tester` владельцем скопированных файлов.
  ## Bundler работает от его имени и сможет обновить `Gemfile.lock`, если
  ## изменятся зависимости в `Gemfile`.
  ##
  COPY --chown=tester:tester source/ .

  ## Сгенерировать файлы сборки Ninja для `sample-0007` по пресету `test`
  RUN cmake --preset test

  ## Собрать `status-provider-test` для запуска модульных проверок через CTest
  RUN cmake --build --preset test --target status-provider-test

  ## Собрать приложение `sample-0007` с поддержкой Spix для интеграционных тестов
  RUN cmake --build --preset test --target sample-0007

  ## Установить зависимости для используемого в проекте кода Ruby
  RUN bundle install

  ## Добавить шрифт `Iosevka Aile Semibold` для использования в интерфейсе приложения
  COPY source/assets/fonts/iosevka-aile-semibold.ttf /usr/share/fonts/iosevka-aile/

## Подготовить образ для запуска собранного приложения
##
## На этом этапе устанавливаются зависимости для запуска и размещается
## программа, собранная на этапе `build`. Отдельный этап позволяет получить
## итоговый образ, который не содержит лишнего неиспользуемого груза сборочных
## зависимостей.
FROM ${BASE} AS run

  ## Установить плагин Qt `xcb` для подключения к X-серверу хоста
  RUN apk add qt6-qtbase-x11

  ## Установить модули QML и Qt Quick для обеспечения работы интерфейса приложения
  RUN apk add qt6-qtdeclarative

  ## Добавить шрифт `Iosevka Aile Semibold` для использования в интерфейсе приложения
  COPY source/assets/fonts/iosevka-aile-semibold.ttf /usr/share/fonts/iosevka-aile/

  ## Перенести исполняемый файл, собранный на этапе `build` в образ запуска
  COPY --from=build /build/build-release/sample-0007 /usr/local/bin/sample-0007

  ## Создать пользователя `user` для запуска приложения с обычными правами
  RUN adduser --disabled-password user

  ## Выполнять последующие команды от указанного пользователя
  USER user

  ## Запустить приложение при старте контейнера
  ENTRYPOINT ["/usr/local/bin/sample-0007"]

