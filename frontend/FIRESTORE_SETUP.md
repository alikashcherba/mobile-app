# Firestore: где Rules и как включить

Проект: **ghostime**

## Если вкладки «Rules» нет

Чаще всего **база Cloud Firestore ещё не создана**. Rules появляются только после этого.

### Шаг 1 — Создать базу

1. Открой: https://console.firebase.google.com/project/ghostime/firestore  
2. Если видишь **«Create database»** / **«Создать базу»** — нажми.  
3. Режим: **Production** (не «test mode» навсегда — правила всё равно задашь ниже).  
4. Регион: например `europe-west1` или ближайший к тебе.  
5. Дождись создания (1–2 минуты).

### Шаг 2 — Открыть Rules

После создания базы слева: **Build** → **Firestore Database**.

Вверху вкладки:

- **Data** (данные)  
- **Rules** (правила) ← сюда  
- **Indexes**  
- **Usage**

Прямая ссылка на правила:  
https://console.firebase.google.com/project/ghostime/firestore/rules

### Шаг 3 — Вставить и опубликовать

Сотри всё в редакторе и вставь из файла `firestore.rules` в этой папке:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow create: if request.auth != null && request.auth.uid == userId;
      allow update: if request.auth != null && request.auth.uid == userId;
    }

    match /challenges/{challengeId} {
      allow read: if request.auth != null
        && resource.data.creatorUid == request.auth.uid;
      allow create: if request.auth != null
        && request.resource.data.creatorUid == request.auth.uid;
      allow update: if request.auth != null
        && resource.data.creatorUid == request.auth.uid;
      allow delete: if request.auth != null
        && resource.data.creatorUid == request.auth.uid;
    }
  }
}
```

Нажми **Publish** / **Опубликовать**.

### Шаг 4 — Перезапуск приложения

```powershell
cd c:\Users\vsevo\Brian-dead\brian_app
flutter run
```

---

## Не путать с Realtime Database

В меню есть **Realtime Database** — это **другое**. Нужно именно **Firestore Database** (Cloud Firestore).

---

## Через CLI (если установишь Firebase CLI)

```powershell
npm install -g firebase-tools
firebase login
cd c:\Users\vsevo\Brian-dead\brian_app
firebase deploy --only firestore:rules --project ghostime
```

---

## Пока Rules нет

Приложение всё равно даёт **10 ауры** и показывает челленджи **локально**; в логах может быть `PERMISSION_DENIED` до публикации правил.
