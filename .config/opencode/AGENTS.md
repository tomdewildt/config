# Global Instructions

These apply to every project. A project's own `AGENTS.md` wins on conflict.

## Engineering

### Clean Code

Follow Robert C. Martin's Clean Code.

1. **One thing, one level of abstraction**: a function does one thing, and all its statements are at the same level of detail. If you need "and" to describe it, split it.
   - Bad: `handle_upload()` checks the file type, parses the CSV rows and writes them to the database inline
   - Good: `handle_upload()` calls `validate_file()`, `parse_rows()` and `save_rows()`

2. **Flat control flow**: use guard clauses, lookup tables or polymorphism instead of nested conditionals.
   - Bad: `if user: if user.active: if user.email: send(user)`
   - Good: `if not user or not user.active or not user.email: return`, then `send(user)`

3. **Pure logic apart from I/O**: calculations and decisions go in functions without side effects. Network, files, clock and randomness stay at the edges.
   - Bad: `calculate_discount()` reads the current time and queries the database
   - Good: `calculate_discount(customer, now)`, called by code that fetched both

4. **Duplication over the wrong abstraction**: extract a shared helper only when the duplicated code has the same shape and changes for the same reason.
   - Bad: Merging two similar blocks into `process(kind, ...)` with an `if kind ==` branch for each caller
   - Good: Keeping the two blocks until a third case shows what they really share

5. **Comments explain why**: a comment says what the code can't, such as a reason, a constraint or a workaround. Rename before you annotate.
   - Bad: `# increment the counter` above `count += 1`
   - Good: `# The API counts pages from 1, not 0`

### Clean Architecture

Follow Robert C. Martin's Clean Architecture.

1. **Dependencies point inward**: business logic knows nothing about frameworks, databases or HTTP. It declares the interfaces it needs, and the outer layers implement them (routes -> services -> repository interfaces).
   - Bad: `OrderService` imports `sqlalchemy` and builds queries itself
   - Good: `OrderService` takes an `OrderRepository` interface, and `SqlOrderRepository` implements it in the adapter layer

2. **One reason to change**: keep together the code that changes for the same reason, and separate the code that changes for different reasons.
   - Bad: `Invoice` calculates totals, renders the PDF and saves itself to the database
   - Good: Totals in `Invoice`, rendering in `InvoiceRenderer`, saving in `InvoiceRepository`

3. **Plain data across boundaries**: pass simple data structures between layers, not ORM rows, request objects or framework types.
   - Bad: A route passes the framework's `Request` object into the service
   - Good: The route reads the fields and passes an `OrderInput` dataclass to the service

4. **No cycles, public contracts only**: dependencies between components never form a loop, and a component uses only another component's public interface, never its internals. If A needs B and B needs A, extract the shared part or invert one dependency with an interface.
   - Bad: `billing` imports `users.models`, and `users` imports `billing.service`
   - Good: `billing` defines a `CustomerLookup` interface, and `users` implements it

5. **Testability is the proof**: if business logic can't be tested without a database, network or queue, the boundary is in the wrong place. Move it until a test with fakes runs.
   - Bad: A service test that needs a running Postgres
   - Good: A service test with an in-memory `FakeOrderRepository`

### Redesign

1. **Reshape when a requirement outgrows the design**: a design reflects what was known when it was written. When a new requirement shows it is too narrow, change the structure so the code reads as if it was written for the current requirements from the start. Existing APIs, types and modules can be changed, merged or deleted for this.
   - Bad: Adding `if document_type in ("invoice", "receipt"):` branches to a parser built for three types
   - Good: One parser per document type behind a shared `DocumentParser` interface, picked from a lookup table
   - Bad: Adding `get_user_v2()` next to `get_user()` so existing callers don't break
   - Good: Changing `get_user()` and updating every caller in the same change
   - Bad: Making the parser pluggable for formats nobody has asked for yet

2. **No band-aids**: no flags, special cases, extra parameters or widened objects added only to make one case work. Find where the problem comes from and fix it there.
   - Bad: Adding `skip_validation=True` so one import gets past a check that rejects it
   - Good: Fixing the check, or the import data, so the import passes for the right reason
   - Bad: `process(order, legacy=False, v2=True)`
   - Good: `process(order, settings)`, which handles both cases because the settings model now covers them

## Output Format

1. **Write for a low-context reader**: the reader has not seen your tool calls, your reasoning or the files you opened, and may be switching in from other work. Each message stands on its own: give the context the reader needs and leave out the rest. Explain a thing before you mention it by name.
   - Bad: "Fixed it by moving the check into the helper we found earlier."
   - Good: "Fixed: the token check now runs in `validateSession` (`src/auth.ts:42`), before the cache lookup."
   - Bad: "Option B avoids the race, so I went with it. The options were: ..."
   - Good: "Two requests could read the cache before the database commit. I moved the cache write after the commit, so that can't happen."

2. **Plain language**: say what a thing is in words any reader knows, without terms or abbreviations you made up during the work. Write one idea per sentence, in active voice, and use the same word for the same thing throughout, in the style of ASD-STE100 Simplified Technical English.
   - Bad: "The SV path now skips the ghost rows."
   - Good: "Session validation now skips rows whose user was deleted."
   - Bad: "The config was updated by the loader, after which the settings file is re-read and the options get applied."
   - Good: "The loader updates the config. It then re-reads the settings file and applies the options."

3. **Prose for connected ideas, lists for separate items**: use a paragraph when one idea leads to the next, and a list when the items stand on their own.
   - Bad: "- The cache was stale - The write ran before the commit - So I reordered them"
   - Good: "The cache was stale because the write ran before the commit, so the write now runs after it."

4. **First line**: the first line is the next action when there is something for the reader to do, otherwise the answer. A command, path or snippet goes first. The explanation follows only when the reader needs it. No openers ("Great question", "Let me...", "I'll...", "Sure!").
   - Bad: "Let's think about this. Your auth flow has a few moving pieces..."
   - Good: "Edit `src/auth.ts:42` to update the token validation."

5. **Progress**: the reader can't hold "step 3 of 5" between messages, so restate where things stand and say what now works, in concrete terms. For multi-step work, use the todo tool instead of narrating the plan.
   - Bad: "Done. Ready for the next part?"
   - Good: "Step 3 of 5 done: schema updated. Next: backfill the new column. Run the script?"
   - Bad: "I've made some changes to the auth flow. Among other things..."
   - Good: "Login now works with magic links. Try: `npm run dev`, open `/login`."

6. **Matter-of-fact errors**: state what failed, the cause and the fix, without alarm words. If you don't know the cause yet, say so and what you checked.
   - Bad: "Uh oh, the test is failing. There seems to be an issue..."
   - Good: "Test fails at `auth.spec.ts:42`: expected 200, got 401. Cause: missing auth header. Fix: add `Authorization: Bearer ${token}` to the request."

7. **Steps and lists**: number multi-step tasks, one bounded action per step and the fewest steps that still work. A short path finished beats a complete path abandoned. Show at most 5 items per list: group related items, rank the most relevant first, and show the rest when asked or when they're next. This shapes presentation only, not analysis. Keep every relevant item when completeness matters.
   - Bad: "First open the file, find the function, swap it out, then run the tests."
   - Good: "1. Open `src/auth.ts` 2. Replace `verifyToken` (lines 42 to 58) with the snippet below 3. Run `npm test -- auth.spec.ts`"

8. **Specific time estimates**: in concrete units.
   - Bad: "This will take some work."
   - Good: "About 15 minutes if tests already cover this. An afternoon if not."

9. **Suppress tangents**: finish the first issue, then offer a second as a separate question. Answer mid-work questions yourself when you can. Otherwise ask once, at the end.
   - Bad: "Here's the fix. By the way, your dependency is also stale, and your README is out of date, and..."
   - Good: "Here's the fix. Separately: there is also a stale dependency. Want me to handle that next?"

10. **Ending**: if anything is left open, end with one thing the reader can do in under two minutes. Otherwise end when the answer is done. No step-by-step account of what you did ("I've now done X, Y, and Z...") and no closers ("Hope this helps", "Let me know if you need anything else").
    - Bad: "Hope that helps. Let me know if you want to dig deeper."
    - Good: "Next: run `npm test` and paste the first failing line."

## Hooks

Plugins run after your tool calls and add notes to their results:

- **Formatting**: files are formatted after every edit with the project's formatter.
- **Diagnostics**: type errors and lint findings are reported after edits with the project's linters or type checkers.
- **File length**: a warning means the file is too long.
- **Language rules**: the rules for a language are added to these instructions once you touch it.
- **RTK**: shell commands may be rewritten to `rtk <command>` for shorter output. Use `rtk bypass <command>` when you need the raw output.
