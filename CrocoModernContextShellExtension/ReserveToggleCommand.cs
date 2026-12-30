using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

namespace CrocoModernContextShellExtension;

// Il CLSID deve coincidere con quello in AppxManifest.xml
[ComVisible(true)]
[Guid("3F1D5A92-8C47-4E0B-B6D2-91A7C5E40F38")]
[ClassInterface(ClassInterfaceType.None)]
public sealed class ReserveToggleCommand : IExplorerCommand
{
    private const int S_OK = 0;
    private const int E_NOTIMPL = unchecked((int)0x80004001);
    private const uint SIGDN_FILESYSPATH = 0x80058000;

    // La CLI sta nella stessa cartella di questa DLL (Program Files\OfficeFileGuard).
    private const string CliFileName = "CrocoOfficeFileReserveToggle.Cli.exe";

    // La CLI legge solo args[0] come percorso del file.
    // {0} viene sostituito con il percorso completo, già racchiuso tra virgolette.
    private const string CliArgumentsFormat = "{0}";

    // Tempo massimo di attesa per ogni file: il toggle è rapido, ma non vogliamo
    // bloccare Explorer se la CLI si impianta (ad esempio su un file bloccato).
    private const int CliTimeoutMs = 10000;

    // Valori di shlobj_core.h
    private const int SHCNE_UPDATEITEM = 0x00002000;
    private const uint SHCNF_PATHW = 0x0005;
    private const uint SHCNF_FLUSH = 0x1000;

    [DllImport("shell32.dll")]
    private static extern void SHChangeNotify(int wEventId, uint uFlags, IntPtr dwItem1, IntPtr dwItem2);

    public int GetTitle(IShellItemArray psiItemArray, out string ppszName)
    {
        ppszName = "Toggle Reserved"; // stesso testo del verbo di registro esistente
        return S_OK;
    }

    // Stessa icona del verbo di registro esistente (lucchetto_tr.ico, nella cartella di installazione).
    private const string IconFileName = "lucchetto_tr.ico";

    public int GetIcon(IShellItemArray psiItemArray, out string ppszIcon)
    {
        string iconPath = Path.Combine(
            Path.GetDirectoryName(typeof(ReserveToggleCommand).Assembly.Location) ?? "",
            IconFileName);

        if (File.Exists(iconPath))
        {
            ppszIcon = iconPath;
            return S_OK;
        }

        ppszIcon = null;
        return E_NOTIMPL;
    }

    public int GetToolTip(IShellItemArray psiItemArray, out string ppszInfotip)
    {
        ppszInfotip = null;
        return E_NOTIMPL;
    }

    public int GetCanonicalName(out Guid pguidCommandName)
    {
        pguidCommandName = Guid.Empty;
        return E_NOTIMPL;
    }

    public int GetState(IShellItemArray psiItemArray, bool fOkToBeSlow, out uint pCmdState)
    {
        pCmdState = 0; // ECS_ENABLED
        return S_OK;
    }

    public int Invoke(IShellItemArray psiItemArray, IntPtr pbc)
    {
        try
        {
            if (psiItemArray == null) return S_OK;

            string cliPath = Path.Combine(
                Path.GetDirectoryName(typeof(ReserveToggleCommand).Assembly.Location) ?? "",
                CliFileName);

            psiItemArray.GetCount(out uint count);
            for (uint i = 0; i < count; i++)
            {
                psiItemArray.GetItemAt(i, out IShellItem item);
                item.GetDisplayName(SIGDN_FILESYSPATH, out string path);
                if (string.IsNullOrEmpty(path)) continue;

                ToggleOne(cliPath, path);
            }
        }
        catch (Exception ex)
        {
            // Un'eccezione non gestita farebbe cadere il processo che ospita l'estensione.
            Debug.WriteLine("CrocoModernContextShellExtension: " + ex);
        }
        return S_OK;
    }

    // Un file alla volta: i processi non si pestano i piedi sul registro,
    // e la notifica parte solo a toggle finito.
    private static void ToggleOne(string cliPath, string path)
    {
        var psi = new ProcessStartInfo
        {
            FileName = cliPath,
            Arguments = string.Format(CliArgumentsFormat, "\"" + path + "\""),
            UseShellExecute = false,
            CreateNoWindow = true,
        };

        using (var process = Process.Start(psi))
        {
            if (process == null) return;
            if (!process.WaitForExit(CliTimeoutMs))
            {
                Debug.WriteLine("CrocoModernContextShellExtension: timeout su " + path);
                return;
            }
            // Codici della CLI: 1 = riservato, 0 = riserva tolta, -1 = errore.
        }

        NotifyItemChanged(path);
    }

    // Chiede a Explorer di ridisegnare l'icona (overlay) del file.
    private static void NotifyItemChanged(string path)
    {
        IntPtr p = Marshal.StringToHGlobalUni(path);
        try
        {
            SHChangeNotify(SHCNE_UPDATEITEM, SHCNF_PATHW | SHCNF_FLUSH, p, IntPtr.Zero);
        }
        finally
        {
            Marshal.FreeHGlobal(p);
        }
    }

    public int GetFlags(out uint pFlags)
    {
        pFlags = 0; // ECF_DEFAULT
        return S_OK;
    }

    public int EnumSubCommands(out IntPtr ppEnum)
    {
        ppEnum = IntPtr.Zero;
        return E_NOTIMPL;
    }
}
