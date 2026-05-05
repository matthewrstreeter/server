# HyperV-CreateVM.ps1
# This script creates a new Hyper-V virtual machine with specified parameters, including memory, CPU, and boot order.
# It also adds a DVD drive with a specified ISO for installation and launches the VM console.
# Note: Ensure you have the necessary permissions to create VMs and access the specified paths.
# V1.0 - 4-May-2026 - Initial version

# --- 1. Define Variables ---
$VMName      = "MyNewVM" # Change this to your desired VM name
$RootPath    = "C:\Hyper-V\VMs" # Change this to your desired root path for VMs (ensure it exists and has enough space)
$VMPath      = Join-Path $RootPath $VMName
$VHDPath     = Join-Path $VMPath "$VMName.vhdx"
$VMSwitch    = "Default Switch" # Change this to your desired virtual switch name (ensure it exists in Hyper-V)
$ISOPath     = "\\Path\to\ISOs\Windows-Server-2025.iso" # Change this to the path of the ISO (ensure it's accessible from this machine)

# --- 2. Create the Directory ---
if (!(Test-Path $VMPath)) { 
    New-Item -Path $VMPath -ItemType Directory -Force 
}

# --- 3. Define Splatting Hashtable ---
$VMParams = @{
    Name               = $VMName
    MemoryStartupBytes = 2GB # Initial memory allocation (can be adjusted later with dynamic memory)
    Generation         = 2
    Path               = $VMPath
    NewVHDPath         = $VHDPath
    NewVHDSizeBytes    = 40GB # Size of the virtual hard disk (adjust as needed)
    SwitchName         = $VMSwitch
}

# --- 4. Execution ---
try {
    # 1. Create the VM
    New-VM @VMParams

    # 2. Add a DVD Drive and load the ISO
    Add-VMDvdDrive -VMName $VMName -Path $ISOPath

    # 3. Hardware Tweaks
    Set-VMMemory -VMName $VMName -DynamicMemoryEnabled $true -MinimumBytes 512MB -MaximumBytes 4GB # Enable dynamic memory and set limits
    Set-VMProcessor -VMName $VMName -Count 2 # Set the number of virtual processors
    Set-VM -VMName $VMName -CheckpointType Disabled # Disable checkpoints for better performance (optional)

    # 4. Set the Boot Order (DVD > HDD > Network)
    $DvdDrive = Get-VMDvdDrive -VMName $VMName
    $HardDrive = Get-VMHardDiskDrive -VMName $VMName
    $NetworkAdapter = Get-VMNetworkAdapter -VMName $VMName
    
    $NewBootOrder = @($DvdDrive, $HardDrive, $NetworkAdapter)
    Set-VMFirmware -VMName $VMName -BootOrder $NewBootOrder

    Write-Host "Success: VM created and boot order set (DVD first). Launching console..." -ForegroundColor Green

    # 5. Launch the VM
    Start-VM -Name $VMName
    vmconnect localhost $VMName
}
catch {
    Write-Error "An error occurred: $($_.Exception.Message)"
} 
