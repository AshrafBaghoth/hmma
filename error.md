Image upload failed because Firebase App Check rejected the request. Register the debug token printed in the debug console, then try again.

The Debug Console also shows:

E/StorageException (7052): StorageException has occurred.
E/StorageException (7052): The operation was canceled.
E/StorageException (7052): Code: -13040 HttpResult: 0
W/StorageUtil (7052): Error getting App Check token; using placeholder token instead.
Error: com.google.firebase.FirebaseException: Too many attempts.

The main issue is Firebase App Check rejecting the Storage upload request.