# Security Standards

Security guidance for writing and reviewing code, stored as Markdown.

| Folder | What it is | Use it for |
| --- | --- | --- |
| [cheatsheets/](cheatsheets/README.md) | 139 [OWASP Cheat Sheets](https://cheatsheetseries.owasp.org), grouped by topic | How to do a specific thing safely: storing secrets, preventing SQL injection, handling JWTs |
| [asvs/](asvs/README.md) | [OWASP ASVS 5.0](https://owasp.org/www-project-application-security-verification-standard/), 17 chapters, 345 requirements | A checklist to verify an application during design, code review or audit |

## Quick links

- **Secrets:** [Secrets Management](cheatsheets/Secrets_Management_Cheat_Sheet.md), [Key Management](cheatsheets/Key_Management_Cheat_Sheet.md), [Password Storage](cheatsheets/Password_Storage_Cheat_Sheet.md), [Cryptographic Storage](cheatsheets/Cryptographic_Storage_Cheat_Sheet.md)
- **Injection:** [SQL Injection Prevention](cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.md), [Query Parameterization](cheatsheets/Query_Parameterization_Cheat_Sheet.md), [Injection Prevention](cheatsheets/Injection_Prevention_Cheat_Sheet.md), [OS Command Injection](cheatsheets/OS_Command_Injection_Defense_Cheat_Sheet.md)
- **Web:** [XSS Prevention](cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.md), [CSRF Prevention](cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.md), [Content Security Policy](cheatsheets/Content_Security_Policy_Cheat_Sheet.md), [HTTP Headers](cheatsheets/HTTP_Headers_Cheat_Sheet.md)
- **Auth:** [Authentication](cheatsheets/Authentication_Cheat_Sheet.md), [Session Management](cheatsheets/Session_Management_Cheat_Sheet.md), [Authorization](cheatsheets/Authorization_Cheat_Sheet.md), [JWT](cheatsheets/JSON_Web_Token_Cheat_Sheet.md), [OAuth 2.0](cheatsheets/OAuth2_Cheat_Sheet.md)
- **Code review:** [Secure Code Review](cheatsheets/Secure_Code_Review_Cheat_Sheet.md), [Threat Modeling](cheatsheets/Threat_Modeling_Cheat_Sheet.md), [ASVS requirement chapters](asvs/README.md#requirement-chapters-345-requirements)

## Notes

- Images and PDFs referenced by the cheat sheets are linked to the OWASP GitHub repositories rather than copied, so this folder holds only `.md` files.
- Each cheat sheet starts with a link to its page on the OWASP site. ASVS file names drop the `0x10-` style prefixes from the source repo.

## License

Both the OWASP Cheat Sheet Series and the ASVS are licensed under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Copies and changes must keep
attribution to OWASP and use the same license.

Sources: [OWASP/CheatSheetSeries](https://github.com/OWASP/CheatSheetSeries) and
[OWASP/ASVS](https://github.com/OWASP/ASVS) (`master` branch, imported 2026-11-20).
