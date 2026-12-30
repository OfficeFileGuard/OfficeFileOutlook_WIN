# Changelog

All notable changes to this project will be documented in this file.

The format is inspired by *Keep a Changelog* and the project follows Semantic Versioning whenever practical.

## [3.1.0] - 2027-01-06

### Added

* Support for the modern Windows 11 context menu, allowing users to mark and unmark Office documents without using Shift+right-click.
* Domain whitelist for Outlook Classic, allowing specified external domains to receive reserved attachments without triggering the external-recipient check.

### Improved

* Updated Outlook Classic handling of reserved attachments and external recipients.
* Improved usability and integration with Windows 11.

### Notes

* The domain whitelist is currently available in Outlook Classic only.
* Support for the domain whitelist in New Outlook and Outlook on the web is planned.


## [1.0.0] - 2026-07-01

### Added

* Initial open-source release of OfficeFileGuard.
* Core library for managing the `reserved` Office document property.
* Command-line utility for toggling the reserved state of Office documents.
* Windows Explorer icon overlay integration.
* Microsoft Outlook VSTO add-in for detecting reserved Office documents attached to outgoing emails.
* Unit tests for the core library.
* Project documentation, architecture description, security policy, and contribution guidelines.

### Security

* Privacy-first design.
* Local-only document processing.
* No telemetry.
* No cloud services.
* No data collection.
