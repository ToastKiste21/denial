# Notification hints

deniald owns `org.freedesktop.Notifications` and advertises `actions`, `body`,
`icon-static` and `persistence`. A notification stays until the user dismisses
it, the app closes it, or it is evicted. Only `transient` notifications expire;
a positive `expire_timeout` sets how long the banner stays up.

## Standard hints Denial reads

`urgency`, `category`, `desktop-entry`, `image-data`, `image-path`,
`resident`, `transient`, `suppress-sound`, `sound-name`, `sound-file`,
`action-icons`, `value` (progress), `x`, `y`.

Set `desktop-entry`. A tap runs the `default` action when there is one, and
otherwise focuses or starts the app the entry names.

## Denial hints

Other servers ignore them, so apps can send them everywhere.

| Hint | Type | Meaning |
|---|---|---|
| `x-denial-alert` | `b` | Whether this post shows a banner and wakes the screen. Without it, a new notification alerts and a replacement alerts only when its summary, body or image changed. |
| `x-denial-group` | `s` | Notifications of one app with the same value belong together. Without it, the app is the group. |
| `x-denial-group-summary` | `b` | This notification stands for its group instead of being one of its members. |
| `x-denial-time` | `x` | When it happened, in milliseconds since the epoch. Without it, arrival time. |
| `x-denial-messages` | `a(ss)` | The latest messages of a conversation as (sender, text), oldest first. Denial keeps the last 5. |
| `x-denial-clearable` | `b` | False: the user can't dismiss it and actions don't close it; it stays until the app closes it. Default true. |
| `x-denial-sensitive` | `b` | True: what it says is for the owner alone, such as a one-time code. A locked screen shows the app and no text, title, sender, picture or button of it, also where the user chose to see notifications in full. Unlocked it is like any other. Default false. |

Groups never cross apps: deniald scopes the group to `desktop-entry`, else
the app name, else the D-Bus sender.

## Sound and vibration

A notification that pops up plays the sound the user chose and vibrates, at
most once every two seconds, unless do not disturb is on. Denial leaves both
out when `suppress-sound` is true: set it when your app makes its own sound,
or wants none. It also leaves them out for every category that begins with
`call` or `alarm`, which ring by themselves, and while one of those rings;
during a call it only vibrates. `sound-name` and `sound-file` are read but not
played.

## The lock screen

The user chooses whether the lock screen shows notifications in full, only
each app with how many it has, or none. "Only each app" goes by
`desktop-entry` and the app name, so give both. One with `x-denial-sensitive`
is shown like that even where the others show in full.

## Calls

A call ringing here is category `call.incoming` with urgency critical: its
banner stays until the notification closes, and shows its actions without
being expanded. Post it with `x-denial-clearable` false, and replace it with
a quiet `resident` one of category `call` while the call goes on.

On a phone, while the session is locked and a `call.incoming` or `call`
notification stands whose `desktop-entry` is the calls app the settings name
(`lockScreen.callsApp`, by default `org.denialwm.Calls`), Denial shows that
app's window over the lock screen. The window keeps running, takes touch,
and the screen wakes when it first shows; the keyboard stays with the lock
screen. The app has to be running: whoever posts the call starts it. On
Denial phones Phonewave's `calls-manager` posts both notifications and
starts the calls app when a call rings while the phone is locked.

## Messaging apps

- One notification per conversation, `replaces_id` on every new message.
- `x-denial-group` = the conversation, `x-denial-messages` = its last messages.
- Read receipts and edits that need no attention: `x-denial-alert` false.
- Close it with `CloseNotification` once the conversation is read.

Droidloom maps Android notifications onto the same hints: the Android group
key, the group summary flag, `when`, MessagingStyle messages, and Android's own
heads-up decision as `x-denial-alert`, and `isClearable()` as
`x-denial-clearable`.
