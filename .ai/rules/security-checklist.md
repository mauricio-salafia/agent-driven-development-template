# Security checklist (planner, implementer, code-reviewer)

Apply to every change, whatever the stack. Mark each item pass / fail / n-a in the review. The packs tagged in the plan add the stack-specific items (for example raw markup and JS interop in `ui-blazor`, `dangerouslySetInnerHTML` in `ui-react-typescript`, parameterised queries in the data packs).

## Injection and output

- [ ] Untrusted input is never interpreted as code or markup: no raw HTML rendering, `eval`-style execution or template evaluation of user-influenced content without sanitising.
- [ ] No user input concatenated into queries, commands, scripts, styles, URLs, file paths or log templates; use parameters and encoding APIs.
- [ ] URLs from input are validated (scheme and host allow-list) before navigation, redirect, `href`/`src` or outbound calls.
- [ ] Output is encoded for its context (HTML, attribute, URL, JSON, SQL, shell).

## Authentication, authorization, data

- [ ] Authorization is enforced on the server or API for every operation and resource (including object-level checks); hidden or disabled UI is not a security control.
- [ ] State-changing requests from browsers are protected against CSRF (antiforgery token or same-site cookies plus a non-simple request).
- [ ] No secrets, tokens or keys in source, config files committed to the repo, client bundles or logs. Code shipped to a browser or device is public.
- [ ] No personal data or tokens in logs, URLs, browser storage or telemetry without justification and the agreed masking.
- [ ] Errors shown to users or returned by APIs do not leak stack traces, paths, queries or internals.
- [ ] Input is validated at the trust boundary (type, size, range, format); limits exist for uploads, page sizes and request bodies.

## Dependencies and supply chain

- [ ] New packages are justified, maintained, licence-compatible and free of known vulnerabilities: the dependency audit of the active build pack passes.
- [ ] Scripts and styles loaded from a CDN use Subresource Integrity or are vendored.
- [ ] Dockerfile and compose changes follow `.ai/rules/docker-rules.md`: pinned base image tags (no `latest`), non-root `USER`, no secrets in layers, build args or `ENV`, no `--privileged`, Docker socket or host mounts.

## Runtime safety

- [ ] Outbound calls do not target user-controlled hosts (SSRF); timeouts and redirect handling are set.
- [ ] Deserialization uses typed, bounded input; no polymorphic or binary deserialization of untrusted data.
- [ ] Per-user resources (memory, connections, sessions, queues) are bounded; no unbounded growth driven by input.
- [ ] Content-Security-Policy compatibility is not broken (no new inline script requirement) unless documented.
- [ ] Cryptography uses platform APIs with current algorithms; no home-grown crypto, no secrets compared with non-constant-time equality.
