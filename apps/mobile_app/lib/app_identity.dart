// The app's name, in one place, because a name is a display value and nothing
// else here is.
//
// It is NOT the package name, the storage keys, the Android applicationId or the
// release asset names: those are identifiers, they are what holds his projects
// and what the update check looks for, and renaming them would move his data or
// break an update. A display name and an identifier are two different things,
// and the app collapsed them into one string in 289 files once already.
//
// He chose the name himself, twice, in the app chat on 20 December:
// "منشأ حلو", then "لا لا خليه Monsha" and "متخليش فيه عربي".

/// What the app calls itself where he can read it: the launcher label, the
/// header, the splash, the ownership line, and the title block of a printed
/// sheet.
const String kAppName = 'Monsha';
