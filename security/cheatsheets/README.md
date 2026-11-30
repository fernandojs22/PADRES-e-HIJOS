# OWASP Cheat Sheets

139 cheat sheets from the [OWASP Cheat Sheet Series](https://cheatsheetseries.owasp.org),
grouped by topic. A cheat sheet can fit more than one topic; each is listed once, under its main one.

- [Secrets, Cryptography & Keys](#secrets-cryptography--keys)
- [Injection](#injection)
- [Input Validation & Data Handling](#input-validation--data-handling)
- [Web & Browser Security](#web--browser-security)
- [Authentication & Sessions](#authentication--sessions)
- [Authorization & Access Control](#authorization--access-control)
- [APIs & Services](#apis--services)
- [Logging, Errors & Monitoring](#logging-errors--monitoring)
- [Cloud, Containers & Infrastructure](#cloud-containers--infrastructure)
- [Supply Chain & CI/CD](#supply-chain--cicd)
- [Languages & Frameworks](#languages--frameworks)
- [AI & LLM Security](#ai--llm-security)
- [Secure Design, Threat Modeling & Process](#secure-design-threat-modeling--process)
- [Mobile, IoT & Other Platforms](#mobile-iot--other-platforms)

## Secrets, Cryptography & Keys

- [Secrets Management](Secrets_Management_Cheat_Sheet.md)
- [Key Management](Key_Management_Cheat_Sheet.md)
- [Cryptographic Storage](Cryptographic_Storage_Cheat_Sheet.md)
- [Password Storage](Password_Storage_Cheat_Sheet.md)
- [Post-Quantum Cryptography](Post_Quantum_Cryptography_Cheat_Sheet.md)
- [Pinning](Pinning_Cheat_Sheet.md)
- [DEPRECATED: TLS Cipher String](TLS_Cipher_String_Cheat_Sheet.md)
- [DEPRECATED: Transport Layer Protection](Transport_Layer_Protection_Cheat_Sheet.md)
- [Transport Layer Security](Transport_Layer_Security_Cheat_Sheet.md)
- [HTTP Strict Transport Security](HTTP_Strict_Transport_Security_Cheat_Sheet.md)
- [Workload Identity Federation](Workload_Identity_Federation_Cheat_Sheet.md)

## Injection

- [Injection Prevention](Injection_Prevention_Cheat_Sheet.md)
- [Injection Prevention in Java](Injection_Prevention_in_Java_Cheat_Sheet.md)
- [SQL Injection Prevention](SQL_Injection_Prevention_Cheat_Sheet.md)
- [Query Parameterization](Query_Parameterization_Cheat_Sheet.md)
- [NoSQL Security](NoSQL_Security_Cheat_Sheet.md)
- [Database Security](Database_Security_Cheat_Sheet.md)
- [OS Command Injection Defense](OS_Command_Injection_Defense_Cheat_Sheet.md)
- [LDAP Injection Prevention](LDAP_Injection_Prevention_Cheat_Sheet.md)
- [XPath Injection Prevention](XPath_Injection_Prevention_Cheat_Sheet.md)
- [Server-Side Template Injection Prevention](Server_Side_Template_Injection_Prevention_Cheat_Sheet.md)
- [XML External Entity Prevention](XML_External_Entity_Prevention_Cheat_Sheet.md)
- [XML Security](XML_Security_Cheat_Sheet.md)
- [Deserialization](Deserialization_Cheat_Sheet.md)
- [Prototype Pollution Prevention](Prototype_Pollution_Prevention_Cheat_Sheet.md)
- [Mass Assignment](Mass_Assignment_Cheat_Sheet.md)

## Input Validation & Data Handling

- [Input Validation](Input_Validation_Cheat_Sheet.md)
- [Bean Validation](Bean_Validation_Cheat_Sheet.md)
- [Email Validation and Verification in Identity Systems](Email_Validation_and_Verification_Cheat_Sheet.md)
- [File Upload](File_Upload_Cheat_Sheet.md)
- [Path Traversal Prevention](Path_Traversal_Prevention_Cheat_Sheet.md)
- [Unvalidated Redirects and Forwards](Unvalidated_Redirects_and_Forwards_Cheat_Sheet.md)
- [Server-Side Request Forgery Prevention](Server_Side_Request_Forgery_Prevention_Cheat_Sheet.md)
- [User Privacy Protection](User_Privacy_Protection_Cheat_Sheet.md)

## Web & Browser Security

- [Cross Site Scripting Prevention](Cross_Site_Scripting_Prevention_Cheat_Sheet.md)
- [DOM based XSS Prevention](DOM_based_XSS_Prevention_Cheat_Sheet.md)
- [XSS Filter Evasion](XSS_Filter_Evasion_Cheat_Sheet.md)
- [DOM Clobbering Prevention](DOM_Clobbering_Prevention_Cheat_Sheet.md)
- [Cross-Site Request Forgery Prevention](Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.md)
- [Content Security Policy](Content_Security_Policy_Cheat_Sheet.md)
- [HTTP Security Response Headers](HTTP_Headers_Cheat_Sheet.md)
- [Clickjacking Defense](Clickjacking_Defense_Cheat_Sheet.md)
- [CORS Security](CORS_Security_Cheat_Sheet.md)
- [Cross-site leaks](XS_Leaks_Cheat_Sheet.md)
- [HTML5 Security](HTML5_Security_Cheat_Sheet.md)
- [Cookie Theft Mitigation](Cookie_Theft_Mitigation_Cheat_Sheet.md)
- [Third Party JavaScript Management](Third_Party_Javascript_Management_Cheat_Sheet.md)
- [Web Cache Security](Web_Cache_Security_Cheat_Sheet.md)
- [Web Frontend Security](Web_Frontend_Security_Cheat_Sheet.md)
- [Micro-Frontend Security](Micro_Frontend_Security_Cheat_Sheet.md)
- [Browser Extension Security Vulnerabilities](Browser_Extension_Vulnerabilities_Cheat_Sheet.md)
- [Subdomain Takeover Prevention](Subdomain_Takeover_Prevention_Cheat_Sheet.md)
- [WebSocket Security](WebSocket_Security_Cheat_Sheet.md)

## Authentication & Sessions

- [Authentication](Authentication_Cheat_Sheet.md)
- [Authentication Patterns](Authentication_Patterns_Cheat_Sheet.md)
- [Multifactor Authentication](Multifactor_Authentication_Cheat_Sheet.md)
- [Passkey Security](Passkey_Security_Cheat_Sheet.md)
- [Session Management](Session_Management_Cheat_Sheet.md)
- [Forgot Password](Forgot_Password_Cheat_Sheet.md)
- [Choosing and Using Security Questions](Choosing_and_Using_Security_Questions_Cheat_Sheet.md)
- [Credential Stuffing Prevention](Credential_Stuffing_Prevention_Cheat_Sheet.md)
- [JSON Web Token](JSON_Web_Token_Cheat_Sheet.md)
- [OAuth 2.0 Protocol Cheatsheet](OAuth2_Cheat_Sheet.md)
- [SAML Security](SAML_Security_Cheat_Sheet.md)
- [JAAS](JAAS_Cheat_Sheet.md)
- [Identity Propagation Patterns](Identity_Propagation_Patterns_Cheat_Sheet.md)

## Authorization & Access Control

- [Authorization](Authorization_Cheat_Sheet.md)
- [DEPRECATED: Access Control Cheatsheet](Access_Control_Cheat_Sheet.md)
- [Authorization Patterns](Authorization_Patterns_Cheat_Sheet.md)
- [Authorization Decisions and Output Handling](Authorization_Decisions_And_Output_Handling_Cheat_Sheet.md)
- [Authorization Policy and Data Distribution](Authorization_Policy_And_Data_Distribution_Cheat_Sheet.md)
- [Authorization Regression Testing](Authorization_Regression_Testing_Cheat_Sheet.md)
- [Authorization Testing Automation](Authorization_Testing_Automation_Cheat_Sheet.md)
- [Insecure Direct Object Reference Prevention](Insecure_Direct_Object_Reference_Prevention_Cheat_Sheet.md)
- [Transaction Authorization](Transaction_Authorization_Cheat_Sheet.md)
- [Multi-Tenant Application Security](Multi_Tenant_Security_Cheat_Sheet.md)

## APIs & Services

- [REST Security](REST_Security_Cheat_Sheet.md)
- [REST Assessment](REST_Assessment_Cheat_Sheet.md)
- [GraphQL](GraphQL_Cheat_Sheet.md)
- [gRPC Security](gRPC_Security_Cheat_Sheet.md)
- [Web Service Security](Web_Service_Security_Cheat_Sheet.md)
- [Webhook Security](Webhook_Security_Cheat_Sheet.md)
- [Microservices Security](Microservices_Security_Cheat_Sheet.md)
- [Microservices based Security Arch Doc](Microservices_based_Security_Arch_Doc_Cheat_Sheet.md)
- [Serverless / FaaS Security](Serverless_FaaS_Security_Cheat_Sheet.md)
- [Secure Integration of Third-Party Payment Gateways](Third_Party_Payment_Gateway_Integration_Cheat_Sheet.md)

## Logging, Errors & Monitoring

- [Logging](Logging_Cheat_Sheet.md)
- [Application Logging Vocabulary](Logging_Vocabulary_Cheat_Sheet.md)
- [Error Handling](Error_Handling_Cheat_Sheet.md)
- [Denial of Service](Denial_of_Service_Cheat_Sheet.md)
- [Bot Management and Anti-Automation](Bot_Management_and_Anti-Automation_Cheat_Sheet.md)
- [Virtual Patching](Virtual_Patching_Cheat_Sheet.md)

## Cloud, Containers & Infrastructure

- [Docker Security](Docker_Security_Cheat_Sheet.md)
- [Node.js Docker](NodeJS_Docker_Cheat_Sheet.md)
- [Kubernetes Security](Kubernetes_Security_Cheat_Sheet.md)
- [Infrastructure as Code Security Cheatsheet](Infrastructure_as_Code_Security_Cheat_Sheet.md)
- [Cloud Architecture Security](Secure_Cloud_Architecture_Cheat_Sheet.md)
- [Network segmentation](Network_Segmentation_Cheat_Sheet.md)
- [Zero Trust Architecture](Zero_Trust_Architecture_Cheat_Sheet.md)
- [C-Based Toolchain Hardening](C-Based_Toolchain_Hardening_Cheat_Sheet.md)

## Supply Chain & CI/CD

- [Software Supply Chain Security](Software_Supply_Chain_Security_Cheat_Sheet.md)
- [CI/CD Security](CI_CD_Security_Cheat_Sheet.md)
- [GitHub Actions Security](GitHub_Actions_Security_Cheat_Sheet.md)
- [Dependency Graph & SBOM Best Practices](Dependency_Graph_SBOM_Cheat_Sheet.md)
- [Vulnerable Dependency Management](Vulnerable_Dependency_Management_Cheat_Sheet.md)
- [NPM Security best practices](NPM_Security_Cheat_Sheet.md)

## Languages & Frameworks

- [Java Security](Java_Security_Cheat_Sheet.md)
- [DotNet Security](DotNet_Security_Cheat_Sheet.md)
- [JavaScript and TypeScript Security](JavaScript_and_TypeScript_Security_Cheat_Sheet.md)
- [NodeJS Security](Nodejs_Security_Cheat_Sheet.md)
- [Next.js Security](Nextjs_Security_Cheat_Sheet.md)
- [Django Security](Django_Security_Cheat_Sheet.md)
- [Django REST Framework (DRF)](Django_REST_Framework_Cheat_Sheet.md)
- [FastAPI Security](FastAPI_Security_Cheat_Sheet.md)
- [Laravel](Laravel_Cheat_Sheet.md)
- [Symfony](Symfony_Cheat_Sheet.md)
- [PHP Configuration](PHP_Configuration_Cheat_Sheet.md)
- [Ruby on Rails](Ruby_on_Rails_Cheat_Sheet.md)

## AI & LLM Security

- [AI Agent Security](AI_Agent_Security_Cheat_Sheet.md)
- [LLM Prompt Injection Prevention](LLM_Prompt_Injection_Prevention_Cheat_Sheet.md)
- [MCP (Model Context Protocol) Security](MCP_Security_Cheat_Sheet.md)
- [Retrieval-Augmented Generation (RAG) Security](RAG_Security_Cheat_Sheet.md)
- [Secure AI/ML Model Ops](Secure_AI_Model_Ops_Cheat_Sheet.md)
- [Secure Coding with AI](Secure_Coding_with_AI_Cheat_Sheet.md)
- [AI-Powered Advertising Systems Security](AI-Powered_Advertising_Systems_Security_Cheat_Sheet.md)
- [AML and Sanctions Compliance for AI Agent Payments](AML_Sanctions_AI_Agent_Payments_Cheat_Sheet.md)
- [Verifying Third-Party Agent Execution Evidence](Verifying_Third_Party_Agent_Execution_Evidence_Cheat_Sheet.md)

## Secure Design, Threat Modeling & Process

- [Threat Modeling](Threat_Modeling_Cheat_Sheet.md)
- [Attack Surface Analysis](Attack_Surface_Analysis_Cheat_Sheet.md)
- [Abuse Case (Historical)](Abuse_Case_Cheat_Sheet.md)
- [Secure Product Design](Secure_Product_Design_Cheat_Sheet.md)
- [Business Logic Security](Business_Logic_Security_Cheat_Sheet.md)
- [Secure Code Review](Secure_Code_Review_Cheat_Sheet.md)
- [Legacy Application Management](Legacy_Application_Management_Cheat_Sheet.md)
- [Vulnerability Disclosure](Vulnerability_Disclosure_Cheat_Sheet.md)
- [Security Terminology](Security_Terminology_Cheat_Sheet.md)

## Mobile, IoT & Other Platforms

- [Mobile Application Security](Mobile_Application_Security_Cheat_Sheet.md)
- [Automotive Security](Automotive_Security_Cheat_Sheet.md)
- [Drone Security](Drone_Security_Cheat_Sheet.md)
