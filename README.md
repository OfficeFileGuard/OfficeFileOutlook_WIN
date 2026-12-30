# OfficeFileGuard

OfficeFileGuard is an open-source, privacy-first Windows application designed to reduce the risk of accidental disclosure of Microsoft Office documents.

It allows Office documents to be explicitly marked as **reserved**. When a reserved document is attached to an outgoing email addressed to recipients outside the sender's organization, OfficeFileGuard asks the user for confirmation before the message is sent.

OfficeFileGuard provides an additional layer of protection for individuals and organizations that regularly exchange confidential Microsoft Office documents.

---

## Features

* Mark Microsoft Office documents as **reserved**.
* Windows Explorer context menu integration.
* Support for the modern Windows 11 context menu.
* Outlook Classic add-in that detects reserved Office documents attached to outgoing emails.
* Automatic detection of external recipients.
* Domain whitelist to allow reserved attachments to be sent to specified external domains without triggering the external-recipient check.
* Confirmation dialog before sending reserved documents to non-whitelisted external domains.
* Uses Microsoft Office Open XML custom document properties.
* No proprietary document format.
* Open source under the Apache License 2.0.

**Domain whitelist availability:** currently supported in Outlook Classic only. Support for New Outlook and Outlook on the web is planned.


## What's New in Version 3.1.0

* **Windows 11:** document marking and unmarking are now available directly from the modern context menu, without using Shift+right-click.
* **Domain whitelist:** specify domains that can receive reserved attachments without triggering the external-recipient check. Currently available in Outlook Classic.

---

## Privacy First

The OfficeFileGuard Windows desktop application is designed with a privacy-first approach.

* All document checks and Outlook-related processing take place locally on the user's computer.
* The application does not communicate with external servers or send data outside the computer.
* No documents, attachments, email contents, recipient lists or Outlook data are uploaded.
* No usage analytics or telemetry are collected.

The desktop application reads and updates the metadata required to manage the `reserved` property of Office documents. Processing takes place on the local machine.

The separate add-in for New Outlook and Outlook on the web is documented in the [OWA_Addin repository](https://github.com/OfficeFileGuard/OWA_Addin).

---

## Project History

OfficeFileGuard was originally developed as proprietary software.

Starting with version **1.0.0**, the project has been released as open source under the Apache License 2.0.

Although this GitHub repository is relatively new, OfficeFileGuard is an established project that was actively developed and publicly distributed before its open-source release.

Previous versions have been made available to end users through WinGet and the official OfficeFileGuard website.


## Repository Contents

The solution contains the following projects.


### Production projects

| Project                              | Description                                                                                              |
| ------------------------------------ | -------------------------------------------------------------------------------------------------------- |
| **CrocoOfficeFileGuard.Core**        | Core library implementing Office document inspection and management of the `reserved` document property. |
| **CrocoIconOverlayShellExtension**   | Windows Explorer shell extension providing context menu integration.                                     |
| **CrocoOfficeFileReserveToggle.Cli** | Command-line utility used to add or remove the `reserved` custom document property.                      |
| **OutlookFileGuard_addin**           | Microsoft Outlook VSTO add-in that inspects outgoing emails before sending.                              |

### Test project

| Project                             | Description                      |
| ----------------------------------- | -------------------------------- |
| **CrocoOfficeFileGuard.Core.Tests** | Unit tests for the core library. |

---

## How It Works

OfficeFileGuard stores a Boolean custom document property named **reserved** inside Microsoft Office Open XML documents (`.docx`, `.xlsx`, `.pptx`).

The workflow is straightforward:

1. The user marks a document as **reserved** using the Windows Explorer context menu.
2. The custom property is stored directly inside the Office document.
3. When Outlook Classic sends an email, the add-in inspects its Office attachments.
4. If one or more reserved documents are attached and at least one recipient belongs to an external SMTP domain, OfficeFileGuard checks whether the recipient's domain is included in the whitelist.
5. If the external domain is not whitelisted, OfficeFileGuard asks the user for explicit confirmation before the email is sent.

The whitelist accepts domain names, not individual email addresses.

The Office document itself remains fully compatible with Microsoft Office because the implementation relies on the Open XML standard.

---

## Architecture

The solution is divided into independent components.

* **CrocoOfficeFileGuard.Core** implements Office document inspection and metadata management.
* **CrocoOfficeFileReserveToggle.Cli** modifies Office document properties.
* **CrocoIconOverlayShellExtension** integrates the functionality into the Windows Explorer context menu.
* **OutlookFileGuard_addin** performs email inspection before sending.
* **CrocoOfficeFileGuard.Core.Tests** validates the core library.

Additional implementation details are available in **ARCHITECTURE.md**.

---

## Building

### Requirements

* Visual Studio 2022 or later
* .NET Framework Developer Pack required by the solution
* Microsoft Office for Outlook add-in development
* NuGet Package Restore enabled

Open the solution in Visual Studio and build it normally:

```text
Build → Build Solution
```

---

## Usage

### Mark or unmark a document

Right-click a supported Microsoft Office document and select the OfficeFileGuard command from the context menu.

On Windows 11, the command is available directly in the modern context menu; Shift+right-click is not required.

Supported extensions:
* `.docx`
* `.xlsx`
* `.pptx`

The command toggles the `reserved` document property.


### Send an email in Outlook Classic

Attach one or more Office documents to an email in Outlook.

If reserved documents are detected and at least one recipient belongs to an external SMTP domain, OfficeFileGuard checks the domain whitelist.
If the domain is not whitelisted, OfficeFileGuard asks for confirmation before the email is sent.


### Manage the domain whitelist

The whitelist lets you define domains that can receive reserved attachments without triggering the external-recipient check.
The whitelist is currently available in Outlook Classic only.

---

## Supported File Formats

* Microsoft Word (.docx)
* Microsoft Excel (.xlsx)
* Microsoft PowerPoint (.pptx)

Legacy binary Office formats (`.doc`, `.xls`, `.ppt`) are not supported.

---

## Outlook Compatibility

OfficeFileGuard supports the following Outlook environments through two complementary components:

| **Outlook environment**     | **Component**                                    |
| --------------------------- | ------------------------------------------------ |
| Classic Outlook for Windows | Outlook VSTO add-in included in this repository. |
| New Outlook for Windows     | Separate OfficeFileGuard add-in |
| Outlook on the web          | Separate OfficeFileGuard add-in |

The add-in for New Outlook and Outlook on the web is maintained in the OWA_Addin repository.

**Note:** the domain whitelist is currently supported only by the Outlook Classic VSTO add-in.

---

## Project Status

OfficeFileGuard is actively maintained.

The current version provides a complete end-to-end workflow including:

- Office document marking through the reserved custom property.
- Windows Explorer integration, including the modern Windows 11 context menu.
- Outlook Classic integration to check reserved attachments and external recipients.
- Domain whitelist support in Outlook Classic.
- Automated unit tests.
- Local-only processing in the Windows desktop application.
- No telemetry.

---

## Contributing

Contributions are welcome.

Bug reports, feature requests and pull requests are appreciated.

Please read **CONTRIBUTING.md** before submitting changes.

---

## Security

OfficeFileGuard is intended to reduce accidental information disclosure.

It is **not** a replacement for enterprise Data Loss Prevention (DLP), Information Protection, or document classification systems.

Security reporting instructions are available in **SECURITY.md**.

---

## License

OfficeFileGuard is licensed under the **Apache License 2.0**.

See the **LICENSE** file for details.
