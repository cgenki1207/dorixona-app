using System;
using System.Diagnostics;
using System.IO;
using System.Threading;
using System.Windows;
using Microsoft.Web.WebView2.Core;

namespace PharmacyApp
{
    public partial class MainWindow : Window
    {
        private Process _backendProcess;

        public MainWindow()
        {
            InitializeComponent();
            this.Loaded += MainWindow_Loaded;
            this.Closing += MainWindow_Closing;
        }

        private async void MainWindow_Loaded(object sender, RoutedEventArgs e)
        {
            try
            {
                // 1. Initialize WebView2
                await webView.EnsureCoreWebView2Async(null);
                
                // Hide address bar and dev tools for a native feel
                webView.CoreWebView2.Settings.AreDefaultContextMenusEnabled = false;
                webView.CoreWebView2.Settings.AreDevToolsEnabled = false;

                // 2. Start the Backend
                StartBackend();

                // 3. Wait a bit for server to start, then load
                Thread.Sleep(2000); 
                webView.Source = new Uri("http://127.0.0.1:8123");
            }
            catch (Exception ex)
            {
                MessageBox.Show("Xatolik yuz berdi: " + ex.Message);
            }
        }

        private void StartBackend()
        {
            string appDir = AppDomain.CurrentDomain.BaseDirectory;
            // Assumes a bundled python environment or python.exe is in path
            // When compiled as a single EXE, this logic will be slightly adjusted
            
            ProcessStartInfo start = new ProcessStartInfo();
            start.FileName = "python.exe"; 
            start.Arguments = "backend_runner.py"; 
            start.UseShellExecute = false;
            start.CreateNoWindow = true; // DO NOT SHOW CONSOLE WINDOW
            start.WorkingDirectory = appDir;

            _backendProcess = Process.Start(start);
        }

        private void MainWindow_Closing(object sender, System.ComponentModel.CancelEventArgs e)
        {
            try
            {
                if (_backendProcess != null && !_backendProcess.HasExited)
                {
                    _backendProcess.Kill();
                }
            }
            catch { }
        }
    }
}
