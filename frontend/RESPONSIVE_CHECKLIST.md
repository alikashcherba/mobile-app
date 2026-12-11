# Чеклист: адаптация интерфейса (Responsive Design)

Цель: приложение должно одинаково выглядеть на разных разрешениях и соотношениях сторон.

**Уже есть в проекте:**
- `lib/utils/responsive.dart` — `Responsive.scale(context)`, `Responsive.w(context, value)`, `Responsive.h(context, value)`, `Responsive.sp(context, value)` и расширения: `24.w(context)`, `16.h(context)`, `14.sp(context)`.
- `lib/theme/app_tokens.dart` — токены отступов и радиусов (можно применять как базу и масштабировать: `Responsive.w(context, AppTokens.spacing16)` и т.д.).

**Правила адаптации:**
1. **Размеры (SizedBox, width/height в Container)** — заменить на `Responsive.w(context, value)` / `Responsive.h(context, value)` или на `.w(context)` / `.h(context)` через расширение.
2. **Шрифты (fontSize)** — заменить на `Responsive.sp(context, value)` или `value.sp(context)`.
3. **Padding / Margin / EdgeInsets** — использовать масштабированные значения: `EdgeInsets.fromLTRB(20.w(context), 16.h(context), ...)` или обёртки через Responsive.
4. **Крупные отступы (98, 130 и т.д.)** — привязать к `MediaQuery.paddingOf(context)` где нужно (safe area) или масштабировать через Responsive.
5. **Иконки и аватары** — фиксированные 32×32, 40×40, 80×80 и т.д. заменить на масштабированные размеры.

---

## Приоритет 1 — экраны с наибольшим количеством фиксированных размеров

### 1. `lib/screens/home_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox width 8 | 8 | `8.w(context)` |
| SizedBox height 166, 140 | 166, 140 | `166.h(context)`, `140.h(context)` |
| Аватар 80×80 | 80, 80 | `80.w(context)`, `80.h(context)` |
| Иконки 32×32 | 32 | `32.w(context)` / `32.h(context)` |
| SizedBox 12, 8, 40 | разные | `.w(context)` / `.h(context)` |
| Padding right 130, bottom 12 | 130, 12 | масштабировать или через MediaQuery |
| Padding horizontal 6, vertical 4 | 6, 4 | `6.w(context)`, `4.h(context)` |
| fontSize 24, 22, 20, 17, 16, 13, 12, 10, 14 | все числа | `24.sp(context)` … `14.sp(context)` |

### 2. `lib/screens/challenge_detail_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 100, 200, 8, 24, 12, 28, 4 | много | `.h(context)` для высот |
| width 4, 12 | 4, 12 | `.w(context)` |
| Аватар 40×40 | 40 | `40.w(context)`, `40.h(context)` |
| margin bottom 98 | 98 | масштабировать или safe area |
| padding 24, 12, 16, 14/12 | разные | через Responsive |
| fontSize 48, 55, 18, 14, 12, 11 | все | `.sp(context)` |

### 3. `lib/screens/chat_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 10, 8, 12, 24, 15, 100, 15, 20, 6 | много | `.h(context)` |
| width 12, 6 | 12, 6 | `.w(context)` |
| padding 24, 48, 16, fromLTRB 10,16,20,30, horizontal 15 vertical 10 | разные | масштабировать все через Responsive |
| fontSize 28, 24, 22, 20, 14, 12 | все | `.sp(context)` |

### 4. `lib/screens/friend_chat_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 6, 15, 20, 14, 16, 8; width 12, 6 | много | `.h(context)` / `.w(context)` |
| Аватар/блок 80×80 | 80 | `80.w(context)`, `80.h(context)` |
| padding fromLTRB 20,16,20,30; horizontal 15 vertical 10 | разные | масштабировать |
| fontSize 16, 12, 14, 32, 24, 14 | все | `.sp(context)` |

### 5. `lib/screens/calendar_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 20, 24, 8, 16; width 12, 4 | много | `.h(context)` / `.w(context)` |
| Ячейки дня width 32 | 32 | `32.w(context)` или через grid |
| margin bottom 98, padding 24, 16, 8, 20, 12 | разные | масштабировать |
| fontSize 18, 12, 14, 16 | все | `.sp(context)` |

### 6. `lib/screens/rating_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox width 8, 10, 44, 12; height 10, 4, 2; 40×40 | много | `.w(context)` / `.h(context)` |
| padding (fromLTRB, symmetric) | литералы | масштабировать |
| fontSize 24, 12, 16, 15, 20, 11, 14 | все | `.sp(context)` |

### 7. `lib/screens/create_challenge_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 8, 24, 32; Container height 56 | 8, 24, 32, 56 | `.h(context)` |
| padding 16, contentPadding | разные | масштабировать |
| fontSize 18, 16 | все | `.sp(context)` |

### 8. `lib/screens/main_navigation.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 112, 64; width 19, 57.6, 76.8, 45; height 40 | все | `.h(context)` / `.w(context)` для высоты бара и иконок |
| padding 8 | 8 | масштабировать |

### 9. `lib/screens/profile_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 20, 16, 8, 32, 4; width 16 | разные | `.h(context)` / `.w(context)` |
| Аватар 100×100 | 100 | `100.w(context)`, `100.h(context)` |
| margin bottom 98, padding 24, 16/14 | разные | масштабировать |
| fontSize 40, 28, 14, 20, 12, 16 | все | `.sp(context)` |

### 10. `lib/screens/wallet_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 20, 32, 16, 24, 56, 32; padding 24, 20, 12 | разные | `.h(context)` и масштабированный padding |
| fontSize 55, 60, 24, 18, 14 | все | `.sp(context)` |

---

## Приоритет 2 — общие виджеты (используются на многих экранах)

### 11. `lib/widgets/chat_input_bar.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| Container height 1.2; SizedBox 6, 64×20, 16, 2; 28×28; 8, 5, 4, 12 | разные | `.w(context)` / `.h(context)` |
| fontSize 14, 13, 20 (где ещё не .sp) | 14, 13, 20 | `.sp(context)` |

### 12. `lib/widgets/common_top_bar.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox width 10, 3, 8; Container 30×30 | 10, 3, 8, 30 | `.w(context)` / `.h(context)` |
| fontSize 13, 12, 20 | все | `.sp(context)` |

### 13. `lib/widgets/modal_utils.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 30; Container 40×4, 32×32 | 30, 40, 4, 32 | масштабировать |
| padding fromLTRB 20,30/16,20,20 | разные | масштабировать |
| fontSize 24 | 24 | `.sp(context)` |

### 14. `lib/screens/friends_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| SizedBox height 160, 100; avatar 44×44; 12, 2; icon 28×28 | разные | `.h(context)` / `.w(context)` |
| padding right 130, bottom 12; horizontal 6 vertical 4 | разные | масштабировать |
| fontSize 24, 22, 20, 18, 15, 13, 12, 14 | все | `.sp(context)` |

### 15. `lib/screens/notifications_screen.dart`
| Что адаптировать | Сейчас | Как сделать |
|------------------|--------|-------------|
| Иконки 40×40; SizedBox 10, 8, 4; padding 16 | разные | масштабировать |
| fontSize 16, 18, 13, 11, 15 | все | `.sp(context)` |

---

## Приоритет 3 — остальные файлы

### 16. `lib/widgets/judges_block.dart`
- SizedBox width 8, height 6; Container width 1.5 → масштабировать.
- fontSize 22, 11 → `.sp(context)`.

### 17. `lib/widgets/expandable_search_bar.dart`
- SizedBox width 8; fontSize 16 → `.w(context)`, `.sp(context)`.

### 18. `lib/widgets/animations.dart`
- SizedBox height 8 → `8.h(context)`.

### 19. `lib/widgets/text_bubble.dart`
- padding horizontal 20 vertical 12 → масштабировать.

### 20. `lib/widgets/expand_page_route.dart`
- Проверить все fromLTRB и symmetric padding → заменить на масштабированные значения где нужно.

---

## Уже в хорошем состоянии (мало правок)

- **onboarding_screen.dart**, **problem_screen.dart**, **login_screen.dart** — уже используют `.h(context)`, `.w(context)`, `.sp(context)` и MediaQuery; проверить оставшиеся литералы (например в login_screen 22×22).
- **bot_chat_screen.dart** — активно использует MediaQuery/size; при необходимости заменить оставшиеся фиксированные отступы на масштабированные.
- **expand_page_route.dart** — есть LayoutBuilder, FittedBox, MediaQuery; часть отступов через AppTokens — можно оставить или заменить на масштабированные токены.

---

## Рекомендуемый порядок работ

1. **Общие виджеты:** `common_top_bar.dart`, `modal_utils.dart`, `chat_input_bar.dart` — тогда все экраны сразу получат единый масштаб шапки, модалок и ввода.
2. **Навигация:** `main_navigation.dart` — высота бара и иконки.
3. **Экраны по приоритету:** home_screen → challenge_detail_screen → chat_screen / friend_chat_screen → calendar_screen → rating_screen → create_challenge_screen → profile_screen → wallet_screen → friends_screen → notifications_screen.
4. **Мелкие виджеты:** judges_block, expandable_search_bar, animations, text_bubble, expand_page_route.

После прохода по чеклисту интерфейс будет масштабироваться от одного базового макета (390×844) и выглядеть одинаково на разных телефонах по разрешению и соотношению сторон.
