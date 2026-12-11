# Larp-Fall Launcher 3.1 — interface WPF (Windows PowerShell 5.1, sem dependencias externas).
# Deteccao automatica de GPU via D3D12, presets por hardware, MeshEmu automatico e pagina de apoio.
#   Larp-Fall-Launcher.cmd                      abre o launcher
#   ... larp-fall-launcher.ps1 -ValidateOnly    monta a janela, preenche tudo e sai (teste no Windows)
param([switch]$ValidateOnly)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml
$binDir = $PSScriptRoot
$rootDir = Split-Path -Parent $binDir
Import-Module (Join-Path $binDir 'LarpFall.Core.psm1') -Force
$P = Get-LfPaths $rootDir
$script:state = Read-LfState $P.State
$script:compat = $null
$script:probe = $null
$script:jobs = @{}
$repoUrl = 'https://github.com/Fall3D2/Larp-Fall'
$apiLatest = 'https://api.github.com/repos/Fall3D2/Larp-Fall/releases/latest'

# ===========================================================================
# XAML
# ===========================================================================
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Larp-Fall Launcher" Width="1120" Height="740" MinWidth="1120" MinHeight="740"
        WindowStartupLocation="CenterScreen" ResizeMode="CanMinimize" WindowStyle="None"
        Background="#0A0E15" Foreground="#E8EEF7" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Display" SnapsToDevicePixels="True">
  <WindowChrome.WindowChrome>
    <WindowChrome CaptionHeight="56" ResizeBorderThickness="0" GlassFrameThickness="0" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </WindowChrome.WindowChrome>
  <Window.Resources>
    <SolidColorBrush x:Key="Bg" Color="#0A0E15"/>
    <SolidColorBrush x:Key="Side" Color="#0C111A"/>
    <SolidColorBrush x:Key="Card" Color="#111826"/>
    <SolidColorBrush x:Key="Card2" Color="#172031"/>
    <SolidColorBrush x:Key="Line" Color="#222C3F"/>
    <SolidColorBrush x:Key="Line2" Color="#33415C"/>
    <SolidColorBrush x:Key="Text" Color="#E8EEF7"/>
    <SolidColorBrush x:Key="Muted" Color="#93A1B7"/>
    <SolidColorBrush x:Key="Faint" Color="#6B7890"/>
    <SolidColorBrush x:Key="Cyan" Color="#22D3EE"/>
    <SolidColorBrush x:Key="Ok" Color="#34D399"/>
    <SolidColorBrush x:Key="Warn" Color="#FBBF24"/>
    <SolidColorBrush x:Key="Err" Color="#F87171"/>
    <LinearGradientBrush x:Key="Brand" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#22D3EE" Offset="0"/>
      <GradientStop Color="#6366F1" Offset="0.55"/>
      <GradientStop Color="#A855F7" Offset="1"/>
    </LinearGradientBrush>
    <LinearGradientBrush x:Key="ButtonGrad" StartPoint="0,0" EndPoint="1,0">
      <GradientStop Color="#2563EB" Offset="0"/>
      <GradientStop Color="#7C3AED" Offset="1"/>
    </LinearGradientBrush>
    <FontFamily x:Key="Icons">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>
    <FontFamily x:Key="Display">Segoe UI Variable Display, Segoe UI</FontFamily>
    <FontFamily x:Key="Mono">Cascadia Mono, Consolas</FontFamily>

    <Style x:Key="Eyebrow" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="{StaticResource Mono}"/>
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="Foreground" Value="{StaticResource Faint}"/>
    </Style>
    <Style x:Key="CardBox" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource Card}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="16"/>
      <Setter Property="Padding" Value="18"/>
    </Style>

    <Style x:Key="Primary" TargetType="Button">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="RenderTransformOrigin" Value="0.5,0.5"/>
      <Setter Property="RenderTransform"><Setter.Value><ScaleTransform/></Setter.Value></Setter>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border x:Name="Bd" Background="{StaticResource ButtonGrad}" CornerRadius="12"/>
              <Border x:Name="Shine" Background="White" Opacity="0" CornerRadius="12"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="18,0"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Shine" Property="Opacity" Value="0.10"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="Shine" Property="Opacity" Value="0.18"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Height" Value="36"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{StaticResource Card2}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="10" Padding="14,0">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource Line2}"/>
                <Setter TargetName="Bd" Property="Background" Value="#1B2538"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="Bd" Property="Background" Value="#131B2A"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Tile" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="14" Padding="16,14">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource Line2}"/>
                <Setter TargetName="Bd" Property="Background" Value="#141D2D"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="WinBtn" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Width" Value="40"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="8">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#1A2334"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,2"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="10" Height="42">
              <Grid>
                <Rectangle x:Name="Bar" Width="3" Height="18" RadiusX="1.5" RadiusY="1.5" Fill="{StaticResource Brand}" HorizontalAlignment="Left" Opacity="0"/>
                <StackPanel Orientation="Horizontal" Margin="16,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" FontFamily="{StaticResource Icons}" FontSize="16" Width="22" VerticalAlignment="Center"/>
                  <ContentPresenter Margin="10,0,0,0" VerticalAlignment="Center"/>
                </StackPanel>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#111927"/>
                <Setter Property="Foreground" Value="{StaticResource Text}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#152036"/>
                <Setter TargetName="Bar" Property="Opacity" Value="1"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PresetCard" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="RenderTransformOrigin" Value="0.5,0.5"/>
      <Setter Property="RenderTransform"><Setter.Value><ScaleTransform/></Setter.Value></Setter>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Grid>
              <Border x:Name="Bd" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="14" Padding="14,12">
                <ContentPresenter/>
              </Border>
              <Border x:Name="Ring" BorderBrush="{StaticResource Brand}" BorderThickness="2" CornerRadius="14" Opacity="0" IsHitTestVisible="False"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource Line2}"/>
                <Trigger.EnterActions>
                  <BeginStoryboard><Storyboard>
                    <DoubleAnimation Storyboard.TargetProperty="RenderTransform.ScaleX" To="1.025" Duration="0:0:0.16"/>
                    <DoubleAnimation Storyboard.TargetProperty="RenderTransform.ScaleY" To="1.025" Duration="0:0:0.16"/>
                  </Storyboard></BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard><Storyboard>
                    <DoubleAnimation Storyboard.TargetProperty="RenderTransform.ScaleX" To="1" Duration="0:0:0.2"/>
                    <DoubleAnimation Storyboard.TargetProperty="RenderTransform.ScaleY" To="1" Duration="0:0:0.2"/>
                  </Storyboard></BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Ring" Property="Opacity" Value="1"/>
                <Setter TargetName="Bd" Property="Background" Value="#141E33"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Seg" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="8" Padding="12,7">
              <ContentPresenter HorizontalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{StaticResource Text}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="{StaticResource ButtonGrad}"/>
                <Setter Property="Foreground" Value="White"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <ContentPresenter VerticalAlignment="Center"/>
              <Border x:Name="Track" Grid.Column="1" Width="42" Height="24" CornerRadius="12" Background="#26324A" Margin="14,0,0,0">
                <Ellipse x:Name="Knob" Width="18" Height="18" Fill="#C9D3E3" HorizontalAlignment="Left" Margin="3,0,0,0">
                  <Ellipse.RenderTransform><TranslateTransform/></Ellipse.RenderTransform>
                </Ellipse>
              </Border>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="{StaticResource ButtonGrad}"/>
                <Setter TargetName="Knob" Property="Fill" Value="White"/>
                <Trigger.EnterActions>
                  <BeginStoryboard><Storyboard>
                    <DoubleAnimation Storyboard.TargetName="Knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="18" Duration="0:0:0.18">
                      <DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction>
                    </DoubleAnimation>
                  </Storyboard></BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard><Storyboard>
                    <DoubleAnimation Storyboard.TargetName="Knob" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" To="0" Duration="0:0:0.18">
                      <DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction>
                    </DoubleAnimation>
                  </Storyboard></BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Height" Value="34"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press"
                            IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="Bd" Background="#172031" BorderBrush="#26324A" BorderThickness="1" CornerRadius="9">
                      <TextBlock Text="&#xE70D;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="10" Foreground="#93A1B7"
                                 HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0"/>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="#3A4A6A"/></Trigger>
                      <Trigger Property="IsChecked" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="#6366F1"/></Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}"
                                Margin="12,0,30,0" VerticalAlignment="Center" HorizontalAlignment="Left"/>
              <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
                <Border Background="#141B29" BorderBrush="#2A3650" BorderThickness="1" CornerRadius="10" Margin="0,4,0,0" Padding="4"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                  <ScrollViewer MaxHeight="320" VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="7" Padding="10,7">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Bd" Property="Background" Value="#1F2A40"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter Property="Foreground" Value="#22D3EE"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="232"/>
      <ColumnDefinition Width="*"/>
    </Grid.ColumnDefinitions>

    <!-- ===================== SIDEBAR ===================== -->
    <Border Background="{StaticResource Side}" BorderBrush="{StaticResource Line}" BorderThickness="0,0,1,0">
      <Grid Margin="16,18,16,16">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <StackPanel Orientation="Horizontal" Margin="4,0,0,0">
          <Border Width="40" Height="40" CornerRadius="12" Background="{StaticResource Brand}">
            <TextBlock Text="LF" FontFamily="{StaticResource Display}" FontWeight="Bold" FontSize="16" Foreground="White"
                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
            <TextBlock Text="LARP-FALL" FontFamily="{StaticResource Display}" FontWeight="Bold" FontSize="16"/>
            <TextBlock x:Name="SideVersion" Text="Launcher 3.1" Style="{StaticResource Eyebrow}"/>
          </StackPanel>
        </StackPanel>

        <StackPanel Grid.Row="1" Margin="0,30,0,0">
          <TextBlock Text="MENU" Style="{StaticResource Eyebrow}" Margin="6,0,0,8"/>
          <RadioButton x:Name="NavPlay" Style="{StaticResource Nav}" Tag="&#xE768;" Content="Jogar" GroupName="nav" IsChecked="True"/>
          <RadioButton x:Name="NavGfx" Style="{StaticResource Nav}" Tag="&#xE7F4;" Content="Gráficos" GroupName="nav"/>
          <RadioButton x:Name="NavCompat" Style="{StaticResource Nav}" Tag="&#xE950;" Content="Compatibilidade" GroupName="nav"/>
          <RadioButton x:Name="NavSys" Style="{StaticResource Nav}" Tag="&#xE713;" Content="Sistema" GroupName="nav"/>
          <RadioButton x:Name="NavSupport" Style="{StaticResource Nav}" Tag="&#xEB51;" Content="Apoiar o projeto" GroupName="nav"/>
        </StackPanel>

        <StackPanel Grid.Row="2">
          <Border x:Name="SideGpu" Background="#101724" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="12" Padding="12,10">
            <StackPanel>
              <StackPanel Orientation="Horizontal">
                <Ellipse x:Name="SideGpuDot" Width="8" Height="8" Fill="{StaticResource Warn}" VerticalAlignment="Center"/>
                <TextBlock x:Name="SideGpuMode" Text="Detectando GPU…" Margin="8,0,0,0" FontSize="11.5" Foreground="{StaticResource Muted}"/>
              </StackPanel>
              <TextBlock x:Name="SideGpuName" Text="—" Margin="0,4,0,0" FontSize="12" TextTrimming="CharacterEllipsis" FontWeight="SemiBold"/>
            </StackPanel>
          </Border>
          <Button x:Name="SideGitHub" Style="{StaticResource WinBtn}" Width="Auto" Height="30" HorizontalAlignment="Left" Margin="0,10,0,0">
            <StackPanel Orientation="Horizontal" Margin="6,0">
              <TextBlock Text="&#xE774;" FontFamily="{StaticResource Icons}" FontSize="12" VerticalAlignment="Center"/>
              <TextBlock Text="github.com/Fall3D2/Larp-Fall" Margin="8,0,0,0" FontSize="11.5" VerticalAlignment="Center"/>
            </StackPanel>
          </Button>
        </StackPanel>
      </Grid>
    </Border>

    <!-- ===================== CONTEUDO ===================== -->
    <Grid Grid.Column="1">
      <Grid.RowDefinitions>
        <RowDefinition Height="64"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>

      <Grid Margin="28,0,14,0">
        <StackPanel VerticalAlignment="Center">
          <TextBlock x:Name="PageTitle" Text="Jogar" FontFamily="{StaticResource Display}" FontSize="20" FontWeight="SemiBold"/>
          <TextBlock x:Name="PageSub" Text="Escolha um perfil e entre no jogo." Foreground="{StaticResource Muted}" FontSize="12"/>
        </StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
          <Button x:Name="UpdateBadge" Style="{StaticResource Ghost}" Height="30" Margin="0,0,10,0" Visibility="Collapsed"
                  WindowChrome.IsHitTestVisibleInChrome="True">
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="&#xE896;" FontFamily="{StaticResource Icons}" Foreground="{StaticResource Cyan}" VerticalAlignment="Center"/>
              <TextBlock x:Name="UpdateText" Text="Nova versão" Margin="8,0,0,0" FontSize="12" VerticalAlignment="Center"/>
            </StackPanel>
          </Button>
          <Button x:Name="BtnMin" Style="{StaticResource WinBtn}">
            <TextBlock Text="&#xE921;" FontFamily="{StaticResource Icons}" FontSize="10"/>
          </Button>
          <Button x:Name="BtnClose" Style="{StaticResource WinBtn}">
            <TextBlock Text="&#xE8BB;" FontFamily="{StaticResource Icons}" FontSize="10"/>
          </Button>
        </StackPanel>
      </Grid>

      <Grid Grid.Row="1" Margin="28,4,28,24">

        <!-- ===================== JOGAR ===================== -->
        <Grid x:Name="PagePlay">
          <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
          <Grid.RowDefinitions>
            <RowDefinition Height="212"/>
            <RowDefinition Height="14"/>
            <RowDefinition Height="176"/>
            <RowDefinition Height="18"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="12"/>
            <RowDefinition Height="46"/>
          </Grid.RowDefinitions>

          <Border x:Name="Hero" CornerRadius="20" BorderBrush="#24304A" BorderThickness="1" Background="#0E1522">
            <Grid x:Name="HeroInner" ClipToBounds="True">
              <Ellipse x:Name="BlobA" Width="420" Height="420" Fill="#2563EB" Opacity="0.55" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="-80,-190,0,0">
                <Ellipse.Effect><BlurEffect Radius="120"/></Ellipse.Effect>
                <Ellipse.RenderTransform><TranslateTransform/></Ellipse.RenderTransform>
              </Ellipse>
              <Ellipse x:Name="BlobB" Width="380" Height="380" Fill="#A855F7" Opacity="0.42" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,40,-220">
                <Ellipse.Effect><BlurEffect Radius="120"/></Ellipse.Effect>
                <Ellipse.RenderTransform><TranslateTransform/></Ellipse.RenderTransform>
              </Ellipse>
              <Ellipse x:Name="BlobC" Width="260" Height="260" Fill="#22D3EE" Opacity="0.30" HorizontalAlignment="Center" VerticalAlignment="Top" Margin="160,-170,0,0">
                <Ellipse.Effect><BlurEffect Radius="100"/></Ellipse.Effect>
                <Ellipse.RenderTransform><TranslateTransform/></Ellipse.RenderTransform>
              </Ellipse>
              <Grid Margin="30,26,30,26">
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel VerticalAlignment="Center">
                  <TextBlock x:Name="HeroEyebrow" Text="PRONTO PARA JOGAR" FontFamily="{StaticResource Mono}" FontSize="11" Foreground="#A5F3FC"/>
                  <TextBlock x:Name="HeroTitle" Text="Tudo pronto." FontFamily="{StaticResource Display}" FontSize="34" FontWeight="Bold" Margin="0,6,0,0"/>
                  <TextBlock x:Name="HeroPath" Text="" Foreground="#C7D2E4" FontSize="12.5" Margin="0,6,0,0" TextTrimming="CharacterEllipsis" MaxWidth="460" HorizontalAlignment="Left"/>
                  <WrapPanel x:Name="HeroChips" Margin="0,14,0,0"/>
                </StackPanel>
                <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="24,0,0,0">
                  <Grid>
                    <Border x:Name="PlayGlow" CornerRadius="18" Background="{StaticResource ButtonGrad}" Opacity="0.55" Margin="6">
                      <Border.Effect><BlurEffect Radius="26"/></Border.Effect>
                    </Border>
                    <Button x:Name="BtnPlay" Style="{StaticResource Primary}" Width="236" Height="68" FontSize="20">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE768;" FontFamily="{StaticResource Icons}" FontSize="18" VerticalAlignment="Center"/>
                        <TextBlock Text="JOGAR" Margin="12,0,0,0" FontFamily="{StaticResource Display}" FontWeight="Bold" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                  </Grid>
                  <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,12,0,0">
                    <Button x:Name="BtnBrowse" Style="{StaticResource Ghost}" Height="32">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE8B7;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                        <TextBlock Text="Pasta do jogo" Margin="8,0,0,0" FontSize="12" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                    <CheckBox x:Name="ChkIntro" Style="{StaticResource Switch}" Margin="14,0,0,0" VerticalAlignment="Center">
                      <TextBlock Text="Intro" FontSize="12" Foreground="#C7D2E4"/>
                    </CheckBox>
                  </StackPanel>
                </StackPanel>
              </Grid>
            </Grid>
          </Border>

          <Grid Grid.Row="2">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="1.25*"/>
              <ColumnDefinition Width="14"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Border Style="{StaticResource CardBox}">
              <Grid>
                <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
                <Grid>
                  <TextBlock Text="SUA GPU" Style="{StaticResource Eyebrow}"/>
                  <StackPanel x:Name="Detecting" Orientation="Horizontal" HorizontalAlignment="Right">
                    <Ellipse x:Name="Spinner" Width="12" Height="12" StrokeThickness="2" Stroke="{StaticResource Brand}" StrokeDashArray="3 2" RenderTransformOrigin="0.5,0.5">
                      <Ellipse.RenderTransform><RotateTransform/></Ellipse.RenderTransform>
                    </Ellipse>
                    <TextBlock Text="detectando via D3D12" Margin="6,0,0,0" FontSize="11" Foreground="{StaticResource Faint}"/>
                  </StackPanel>
                </Grid>
                <StackPanel Grid.Row="1" Margin="0,10,0,0">
                  <TextBlock x:Name="GpuName" Text="—" FontFamily="{StaticResource Display}" FontSize="18" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                  <TextBlock x:Name="GpuMeta" Text="" Foreground="{StaticResource Muted}" FontSize="12" Margin="0,2,0,0"/>
                </StackPanel>
                <WrapPanel x:Name="GpuChips" Grid.Row="2" VerticalAlignment="Bottom"/>
              </Grid>
            </Border>
            <Border Grid.Column="2" Style="{StaticResource CardBox}">
              <StackPanel>
                <TextBlock Text="STATUS" Style="{StaticResource Eyebrow}"/>
                <StackPanel x:Name="StatusList" Margin="0,8,0,0"/>
              </StackPanel>
            </Border>
          </Grid>

          <Grid Grid.Row="4">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <Grid Margin="2,0,2,10">
              <TextBlock Text="PERFIL" Style="{StaticResource Eyebrow}" VerticalAlignment="Center"/>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <TextBlock Text="Frame Gen 2x" Foreground="{StaticResource Muted}" FontSize="12" VerticalAlignment="Center"/>
                <CheckBox x:Name="ChkFg" Style="{StaticResource Switch}" Margin="4,0,0,0"/>
              </StackPanel>
            </Grid>
            <UniformGrid x:Name="PresetRow" Grid.Row="1" Rows="1" Columns="5"/>
          </Grid>

          <Button x:Name="SupportBanner" Grid.Row="6" Style="{StaticResource Tile}">
            <Grid>
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="0,-6">
                <TextBlock Text="&#xEB52;" FontFamily="{StaticResource Icons}" Foreground="#F472B6" FontSize="15" VerticalAlignment="Center"/>
                <TextBlock Text="Gostou do meu trabalho?" FontWeight="SemiBold" Margin="10,0,0,0" VerticalAlignment="Center"/>
                <TextBlock Text="Me ajude com algo, um Pix, um presente, sei lá!" Foreground="{StaticResource Muted}" Margin="8,0,0,0" VerticalAlignment="Center"/>
              </StackPanel>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,-6">
                <TextBlock Text="Apoiar" Foreground="{StaticResource Cyan}" FontWeight="SemiBold" VerticalAlignment="Center"/>
                <TextBlock Text="&#xE72A;" FontFamily="{StaticResource Icons}" Foreground="{StaticResource Cyan}" FontSize="11" Margin="8,0,0,0" VerticalAlignment="Center"/>
              </StackPanel>
            </Grid>
          </Button>
        </Grid>

        <!-- ===================== GRAFICOS ===================== -->
        <Grid x:Name="PageGfx" Visibility="Collapsed">
          <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="14"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="14"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <UniformGrid x:Name="PresetRow2" Rows="1" Columns="5" Height="146"/>
          <Border Grid.Row="2" Style="{StaticResource CardBox}" Padding="20,14">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="32"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <StackPanel x:Name="GfxColA"/>
              <StackPanel x:Name="GfxColB" Grid.Column="2"/>
            </Grid>
          </Border>
          <Grid Grid.Row="4">
            <TextBlock x:Name="GfxNote" Text="Valem no próximo início. Dentro do jogo, F10 ajusta upscaler e Frame Gen ao vivo."
                       Foreground="{StaticResource Faint}" FontSize="12" VerticalAlignment="Center"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Button x:Name="BtnGfxReset" Style="{StaticResource Ghost}" Content="Voltar ao recomendado" Margin="0,0,10,0"/>
              <Button x:Name="BtnGfxSave" Style="{StaticResource Primary}" Height="38" Content="Salvar alterações"/>
            </StackPanel>
          </Grid>
        </Grid>

        <!-- ===================== COMPATIBILIDADE ===================== -->
        <Grid x:Name="PageCompat" Visibility="Collapsed">
          <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="1.15*"/>
            <ColumnDefinition Width="14"/>
            <ColumnDefinition Width="*"/>
          </Grid.ColumnDefinitions>
          <Grid>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="14"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <Border Style="{StaticResource CardBox}">
              <StackPanel>
                <TextBlock Text="GPU DETECTADA" Style="{StaticResource Eyebrow}"/>
                <TextBlock x:Name="CGpuName" Text="—" FontFamily="{StaticResource Display}" FontSize="22" FontWeight="SemiBold" Margin="0,8,0,0" TextTrimming="CharacterEllipsis"/>
                <TextBlock x:Name="CGpuMeta" Text="" Foreground="{StaticResource Muted}" Margin="0,2,0,0"/>
                <Border x:Name="CModePill" CornerRadius="10" Background="{StaticResource ButtonGrad}" Padding="12,8" Margin="0,14,0,0" HorizontalAlignment="Left">
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="&#xE945;" FontFamily="{StaticResource Icons}" Foreground="White" VerticalAlignment="Center"/>
                    <TextBlock x:Name="CMode" Text="—" Foreground="White" FontWeight="SemiBold" Margin="8,0,0,0" VerticalAlignment="Center"/>
                  </StackPanel>
                </Border>
              </StackPanel>
            </Border>
            <Border Grid.Row="2" Style="{StaticResource CardBox}">
              <StackPanel>
                <TextBlock Text="CAPACIDADES (CONSULTA DIRETA AO D3D12)" Style="{StaticResource Eyebrow}"/>
                <StackPanel x:Name="FeatureList" Margin="0,8,0,0"/>
              </StackPanel>
            </Border>
          </Grid>
          <Grid Grid.Column="2">
            <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="14"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
            <Border Style="{StaticResource CardBox}">
              <StackPanel>
                <TextBlock Text="O QUE O LAUNCHER APLICA" Style="{StaticResource Eyebrow}"/>
                <StackPanel x:Name="ApplyList" Margin="0,10,0,0"/>
                <TextBlock Text="MESHEMU (PROXY D3D12.DLL)" Style="{StaticResource Eyebrow}" Margin="0,16,0,8"/>
                <Border Background="#0E1420" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="10" Padding="3" HorizontalAlignment="Left">
                  <StackPanel Orientation="Horizontal">
                    <RadioButton x:Name="MeshAuto" Tag="auto" Style="{StaticResource Seg}" Content="Automático" GroupName="mesh"/>
                    <RadioButton x:Name="MeshOn" Tag="on" Style="{StaticResource Seg}" Content="Sempre ligado" GroupName="mesh"/>
                    <RadioButton x:Name="MeshOff" Tag="off" Style="{StaticResource Seg}" Content="Desligado" GroupName="mesh"/>
                  </StackPanel>
                </Border>
                <StackPanel x:Name="WarnList" Margin="0,14,0,0"/>
              </StackPanel>
            </Border>
            <StackPanel Grid.Row="2">
              <WrapPanel>
                <Button x:Name="BtnRedetect" Style="{StaticResource Ghost}" Margin="0,0,8,8">
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="&#xE72C;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                    <TextBlock Text="Detectar novamente" Margin="8,0,0,0" VerticalAlignment="Center"/>
                  </StackPanel>
                </Button>
                <Button x:Name="BtnGpuPref" Style="{StaticResource Ghost}" Margin="0,0,8,8">
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="&#xE7F8;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                    <TextBlock Text="Forçar GPU dedicada" Margin="8,0,0,0" VerticalAlignment="Center"/>
                  </StackPanel>
                </Button>
                <Button x:Name="BtnCopyReport" Style="{StaticResource Ghost}" Margin="0,0,8,8">
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="&#xE8C8;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                    <TextBlock Text="Copiar relatório" Margin="8,0,0,0" VerticalAlignment="Center"/>
                  </StackPanel>
                </Button>
              </WrapPanel>
              <TextBlock TextWrapping="Wrap" Foreground="{StaticResource Faint}" FontSize="11.5"
                         Text="A detecção consulta o próprio D3D12 (Mesh Shaders, SV_Barycentrics, DXR, Shader Model), como faz o fork cgz12345/larp-nomesh-patch v0.6.0, em vez de adivinhar pelo nome da placa."/>
            </StackPanel>
          </Grid>
        </Grid>

        <!-- ===================== SISTEMA ===================== -->
        <Grid x:Name="PageSys" Visibility="Collapsed">
          <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="1.55*"/>
            <ColumnDefinition Width="14"/>
            <ColumnDefinition Width="*"/>
          </Grid.ColumnDefinitions>
          <UniformGrid x:Name="TileGrid" Columns="2" VerticalAlignment="Top"/>
          <StackPanel Grid.Column="2">
            <Border Style="{StaticResource CardBox}">
              <StackPanel>
                <TextBlock Text="AVANÇADO" Style="{StaticResource Eyebrow}" Margin="0,0,0,6"/>
                <CheckBox x:Name="ChkDred" Tag="dred" Style="{StaticResource Switch}" Margin="0,8">
                  <StackPanel><TextBlock Text="Depuração de GPU (DRED)" FontWeight="SemiBold"/>
                    <TextBlock Text="Registra onde a GPU parou num crash 0x887A0006." Foreground="{StaticResource Muted}" FontSize="11.5" TextWrapping="Wrap"/></StackPanel>
                </CheckBox>
                <CheckBox x:Name="ChkHdr" Tag="hdr" Style="{StaticResource Switch}" Margin="0,8">
                  <StackPanel><TextBlock Text="HDR10" FontWeight="SemiBold"/>
                    <TextBlock Text="Requer HDR ligado no Windows." Foreground="{StaticResource Muted}" FontSize="11.5"/></StackPanel>
                </CheckBox>
                <CheckBox x:Name="ChkMfg" Tag="mfgUnlocker" Style="{StaticResource Switch}" Margin="0,8">
                  <StackPanel><TextBlock Text="MFG Unlocker (NVIDIA RTX)" FontWeight="SemiBold"/>
                    <TextBlock Text="Frame generation DLSS em RTX 30/40/50." Foreground="{StaticResource Muted}" FontSize="11.5"/></StackPanel>
                </CheckBox>
              </StackPanel>
            </Border>
            <Border Style="{StaticResource CardBox}" Margin="0,14,0,0">
              <StackPanel>
                <TextBlock Text="ATALHOS NO JOGO" Style="{StaticResource Eyebrow}" Margin="0,0,0,10"/>
                <Grid x:Name="Keys"/>
              </StackPanel>
            </Border>
          </StackPanel>
        </Grid>

        <!-- ===================== APOIAR ===================== -->
        <Grid x:Name="PageSupport" Visibility="Collapsed">
          <Grid.RenderTransform><TranslateTransform/></Grid.RenderTransform>
          <Border CornerRadius="22" BorderBrush="#24304A" BorderThickness="1" Background="#0E1522" VerticalAlignment="Center" Height="470">
            <Grid ClipToBounds="True">
              <Ellipse Width="460" Height="460" Fill="#EC4899" Opacity="0.22" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,-230,-120,0">
                <Ellipse.Effect><BlurEffect Radius="140"/></Ellipse.Effect>
              </Ellipse>
              <Ellipse Width="420" Height="420" Fill="#6366F1" Opacity="0.28" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="-120,0,0,-220">
                <Ellipse.Effect><BlurEffect Radius="140"/></Ellipse.Effect>
              </Ellipse>
              <Grid Margin="44,40">
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="44"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel VerticalAlignment="Center">
                  <Border x:Name="QrBox" Width="300" Height="300" CornerRadius="22" Background="White" Padding="18">
                    <Border.Effect><DropShadowEffect BlurRadius="40" ShadowDepth="0" Color="#6366F1" Opacity="0.45"/></Border.Effect>
                    <Grid>
                      <Image x:Name="QrImage" Stretch="Uniform" RenderOptions.BitmapScalingMode="NearestNeighbor"/>
                      <StackPanel x:Name="QrMissing" VerticalAlignment="Center" HorizontalAlignment="Center">
                        <TextBlock Text="&#xED14;" FontFamily="{StaticResource Icons}" FontSize="44" Foreground="#94A3B8" HorizontalAlignment="Center"/>
                        <TextBlock Text="Coloque o QR em" Foreground="#475569" HorizontalAlignment="Center" Margin="0,10,0,0"/>
                        <TextBlock Text="assets\apoio-qr.png" FontFamily="{StaticResource Mono}" Foreground="#1E293B" HorizontalAlignment="Center"/>
                      </StackPanel>
                    </Grid>
                  </Border>
                  <TextBlock Text="Escaneie com o app do seu banco" Foreground="{StaticResource Muted}" FontSize="12" HorizontalAlignment="Center" Margin="0,14,0,0"/>
                </StackPanel>
                <StackPanel Grid.Column="2" VerticalAlignment="Center">
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="&#xEB52;" FontFamily="{StaticResource Icons}" Foreground="#F472B6" FontSize="14" VerticalAlignment="Center"/>
                    <TextBlock Text="APOIE O LARP-FALL" FontFamily="{StaticResource Mono}" FontSize="11" Foreground="#F9A8D4" Margin="8,0,0,0" VerticalAlignment="Center"/>
                  </StackPanel>
                  <TextBlock Text="Gostou do meu trabalho?" FontFamily="{StaticResource Display}" FontSize="34" FontWeight="Bold" Margin="0,10,0,0" TextWrapping="Wrap"/>
                  <TextBlock x:Name="SupportText" TextWrapping="Wrap" Foreground="#C7D2E4" FontSize="14.5" LineHeight="23" Margin="0,14,0,0"
                             Text="O Larp-Fall é feito nas horas vagas, testado em hardware de verdade e distribuído de graça. Se ele te ajudou a jogar, me ajude com algo: um Pix de qualquer valor, um presente, um café… sei lá! Todo apoio mantém o projeto vivo."/>
                  <WrapPanel Margin="0,24,0,0">
                    <Button x:Name="BtnCopyPix" Style="{StaticResource Primary}" Height="42" Margin="0,0,10,10">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE8C8;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                        <TextBlock Text="Copiar Pix copia e cola" Margin="8,0,0,0" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                    <Button x:Name="BtnDonateLink" Style="{StaticResource Ghost}" Height="42" Margin="0,0,10,10">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE71B;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                        <TextBlock Text="Abrir link de apoio" Margin="8,0,0,0" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                    <Button x:Name="BtnStar" Style="{StaticResource Ghost}" Height="42" Margin="0,0,10,10">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock Text="&#xE734;" FontFamily="{StaticResource Icons}" VerticalAlignment="Center"/>
                        <TextBlock Text="Dar uma estrela no GitHub" Margin="8,0,0,0" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                  </WrapPanel>
                  <TextBlock Text="Não pode contribuir agora? Relatar bugs com o ZIP de diagnóstico já ajuda muito." Foreground="{StaticResource Faint}" FontSize="12" Margin="0,8,0,0" TextWrapping="Wrap"/>
                </StackPanel>
              </Grid>
            </Grid>
          </Border>
        </Grid>
      </Grid>

      <!-- Toast -->
      <Border x:Name="Toast" Grid.Row="1" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,28,30"
              Background="#18223A" BorderBrush="#33415C" BorderThickness="1" CornerRadius="12" Padding="16,12" Visibility="Collapsed" MaxWidth="440">
        <Border.Effect><DropShadowEffect BlurRadius="30" ShadowDepth="6" Opacity="0.5" Color="Black"/></Border.Effect>
        <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
        <StackPanel Orientation="Horizontal">
          <TextBlock x:Name="ToastIcon" Text="&#xE73E;" FontFamily="{StaticResource Icons}" Foreground="{StaticResource Ok}" FontSize="15" VerticalAlignment="Center"/>
          <TextBlock x:Name="ToastText" Text="" Margin="10,0,0,0" TextWrapping="Wrap" MaxWidth="380" VerticalAlignment="Center"/>
        </StackPanel>
      </Border>
    </Grid>
  </Grid>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($node in $xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $name = $node.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name) { $el = $window.FindName($name); if ($el) { $ui[$name] = $el } }
}

# ===========================================================================
# Utilidades de UI
# ===========================================================================
$script:motion = [System.Windows.SystemParameters]::ClientAreaAnimation

function New-Brush([string]$Hex) {
    $b = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString($Hex))
    $b.Freeze(); return $b
}
$BrOk = New-Brush '#34D399'; $BrWarn = New-Brush '#FBBF24'; $BrErr = New-Brush '#F87171'
$BrMuted = New-Brush '#93A1B7'; $BrFaint = New-Brush '#6B7890'; $BrText = New-Brush '#E8EEF7'
$BrChip = New-Brush '#172031'; $BrLine = New-Brush '#26324A'; $BrCyan = New-Brush '#22D3EE'
$FontIcons = New-Object System.Windows.Media.FontFamily 'Segoe Fluent Icons, Segoe MDL2 Assets'
$FontMono = New-Object System.Windows.Media.FontFamily 'Cascadia Mono, Consolas'
$FontDisplay = New-Object System.Windows.Media.FontFamily 'Segoe UI Variable Display, Segoe UI'

function Start-Anim($Target, $Property, [double]$To, [int]$Ms, $From = $null, [switch]$Forever, [switch]$Reverse, [switch]$Linear) {
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation
    $a.To = $To
    if ($null -ne $From) { $a.From = [double]$From }
    $a.Duration = New-Object System.Windows.Duration ([TimeSpan]::FromMilliseconds($Ms))
    if (-not $Linear) {
        $ease = New-Object System.Windows.Media.Animation.SineEase
        $ease.EasingMode = 'EaseInOut'
        if (-not $Forever) { $ease = New-Object System.Windows.Media.Animation.CubicEase; $ease.EasingMode = 'EaseOut' }
        $a.EasingFunction = $ease
    }
    if ($Forever) { $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever }
    if ($Reverse) { $a.AutoReverse = $true }
    $Target.BeginAnimation($Property, $a)
}

function New-Text([string]$Text, [double]$Size = 13, $Brush = $null, [string]$Weight = 'Normal') {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text; $t.FontSize = $Size; $t.FontWeight = $Weight
    if ($Brush) { $t.Foreground = $Brush }
    $t.VerticalAlignment = 'Center'
    return $t
}

function New-Icon([string]$Glyph, $Brush, [double]$Size = 13) {
    $t = New-Text $Glyph $Size $Brush
    $t.FontFamily = $FontIcons
    return $t
}

function New-Chip([string]$Text, $Brush = $null, [string]$Glyph = '') {
    $b = New-Object System.Windows.Controls.Border
    $b.Background = $BrChip; $b.BorderBrush = $BrLine; $b.BorderThickness = 1
    $b.CornerRadius = 8; $b.Padding = '9,4'; $b.Margin = '0,0,6,6'
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    if ($Glyph) { $i = New-Icon $Glyph $Brush 11; $i.Margin = '0,0,6,0'; [void]$sp.Children.Add($i) }
    $t = New-Text $Text 11.5 $(if ($Brush -and -not $Glyph) { $Brush } else { $BrText })
    [void]$sp.Children.Add($t)
    $b.Child = $sp
    return $b
}

function Show-Toast([string]$Text, [string]$Kind = 'ok') {
    $ui.ToastText.Text = $Text
    switch ($Kind) {
        'warn' { $ui.ToastIcon.Text = [string][char]0xE7BA; $ui.ToastIcon.Foreground = $BrWarn }
        'err'  { $ui.ToastIcon.Text = [string][char]0xEA39; $ui.ToastIcon.Foreground = $BrErr }
        'info' { $ui.ToastIcon.Text = [string][char]0xE946; $ui.ToastIcon.Foreground = $BrCyan }
        default { $ui.ToastIcon.Text = [string][char]0xE73E; $ui.ToastIcon.Foreground = $BrOk }
    }
    $ui.Toast.Visibility = 'Visible'
    Start-Anim $ui.Toast ([System.Windows.UIElement]::OpacityProperty) 1 220 0
    Start-Anim $ui.Toast.RenderTransform ([System.Windows.Media.TranslateTransform]::YProperty) 0 260 16
    if ($script:toastTimer) { $script:toastTimer.Stop() }
    $script:toastTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:toastTimer.Interval = [TimeSpan]::FromMilliseconds([math]::Max(3200, $Text.Length * 55))
    $script:toastTimer.Add_Tick({
        $script:toastTimer.Stop()
        Start-Anim $ui.Toast ([System.Windows.UIElement]::OpacityProperty) 0 260
    })
    $script:toastTimer.Start()
}

function Ask([string]$Text, [string]$Title = 'Larp-Fall') {
    [System.Windows.MessageBox]::Show($window, $Text, $Title, 'YesNo', 'Question') -eq 'Yes'
}

function Save-State { Write-LfState $P.State $script:state }

# ===========================================================================
# Paginas
# ===========================================================================
$pages = [ordered]@{
    play    = @{ El = $ui.PagePlay;    Nav = $ui.NavPlay;    Title = 'Jogar';           Sub = 'Escolha um perfil e entre no jogo.' }
    gfx     = @{ El = $ui.PageGfx;     Nav = $ui.NavGfx;     Title = 'Gráficos';        Sub = 'Presets por hardware e ajuste fino do settings.ini.' }
    compat  = @{ El = $ui.PageCompat;  Nav = $ui.NavCompat;  Title = 'Compatibilidade'; Sub = 'O que sua GPU suporta e como o Larp-Fall se adapta a ela.' }
    sys     = @{ El = $ui.PageSys;     Nav = $ui.NavSys;     Title = 'Sistema';         Sub = 'Componentes, manutenção e diagnóstico.' }
    support = @{ El = $ui.PageSupport; Nav = $ui.NavSupport; Title = 'Apoiar o projeto'; Sub = 'Obrigado por estar aqui.' }
}

function Show-Page([string]$Name) {
    foreach ($k in $pages.Keys) {
        $pages[$k].El.Visibility = $(if ($k -eq $Name) { 'Visible' } else { 'Collapsed' })
    }
    $pg = $pages[$Name]
    if (-not $pg.Nav.IsChecked) { $pg.Nav.IsChecked = $true }
    $ui.PageTitle.Text = $pg.Title
    $ui.PageSub.Text = $pg.Sub
    if ($script:motion) {
        Start-Anim $pg.El ([System.Windows.UIElement]::OpacityProperty) 1 240 0
        Start-Anim $pg.El.RenderTransform ([System.Windows.Media.TranslateTransform]::YProperty) 0 320 14
    }
}
foreach ($k in $pages.Keys) {
    $pages[$k].Nav.Add_Checked({ param($s, $e) foreach ($n in $pages.Keys) { if ($pages[$n].Nav -eq $s) { Show-Page $n } } })
}

# ===========================================================================
# Presets
# ===========================================================================
$script:presetButtons = @()

function New-PresetCard($Preset, [string]$Group, [bool]$Compact) {
    $rb = New-Object System.Windows.Controls.RadioButton
    $rb.Style = $window.FindResource('PresetCard')
    $rb.GroupName = $Group
    $rb.Tag = $Preset.Id
    $rb.Margin = '0,0,10,0'
    $sp = New-Object System.Windows.Controls.StackPanel
    $top = New-Object System.Windows.Controls.StackPanel
    $top.Orientation = 'Horizontal'
    $tag = New-Text $Preset.Tag.ToUpperInvariant() 10 $BrMuted
    $tag.FontFamily = $FontMono
    [void]$top.Children.Add($tag)
    $badge = New-Object System.Windows.Controls.Border
    $badge.Background = $window.FindResource('ButtonGrad'); $badge.CornerRadius = 6; $badge.Padding = '6,1'; $badge.Margin = '8,0,0,0'
    $bt = New-Text 'RECOMENDADO' 9.5 (New-Brush '#FFFFFF') 'SemiBold'
    $bt.FontFamily = $FontMono
    $badge.Child = $bt
    $badge.Visibility = 'Collapsed'
    [void]$top.Children.Add($badge)
    [void]$sp.Children.Add($top)
    $name = New-Text (Get-LfPresetLabel $Preset.Id) 16 $BrText 'SemiBold'
    $name.FontFamily = $FontDisplay
    $name.Margin = '0,8,0,0'
    [void]$sp.Children.Add($name)
    $res = $Preset.Resolution -replace 'x', '×'
    $fg = $(if ($Preset.FrameGen) { 'FG 2x' } else { 'sem FG' })
    $line = New-Text ("$res · " + (Get-LfModeLabel $Preset.Mode) + " · $fg") 11 $BrCyan
    $line.Margin = '0,4,0,0'
    $line.TextTrimming = 'CharacterEllipsis'
    [void]$sp.Children.Add($line)
    if (-not $Compact) {
        $blurb = New-Text (Get-LfPresetBlurb $Preset.Id) 11.5 $BrMuted
        $blurb.TextWrapping = 'Wrap'; $blurb.Margin = '0,8,0,0'; $blurb.LineHeight = 16
        [void]$sp.Children.Add($blurb)
    }
    $rb.Content = $sp
    $rb.Add_Click({ param($s, $e) Set-Preset ([string]$s.Tag) })
    $script:presetButtons += [pscustomobject]@{ Id = $Preset.Id; Button = $rb; Badge = $badge }
    return $rb
}

function Get-LfPresetLabel([string]$Id) {
    switch ($Id) { 'estavel' { 'Estável' } 'desempenho' { 'Máximo FPS' } 'equilibrado' { 'Equilibrado' } 'qualidade' { 'Alta Nitidez' } 'ultra' { 'Ultra 1440p' } default { $Id } }
}
function Get-LfPresetBlurb([string]$Id) {
    switch ($Id) {
        'estavel'     { '720p, 30 FPS, sem Frame Gen. Para 4 GB, integradas e para isolar travamentos.' }
        'desempenho'  { '936p + FSR Desempenho + FG 2x. 40-50+ FPS exibidos na RX 5700 XT.' }
        'equilibrado' { '1080p + FSR Equilibrado + FG 2x. 32-39 FPS exibidos na RX 5700 XT.' }
        'qualidade'   { '1080p + FSR Qualidade e mais distância de detalhe. 8 GB+ ou GPU nativa.' }
        'ultra'       { '1440p, sombras e reflexos altos. RDNA 2+/RTX com 10 GB+.' }
    }
}
function Get-LfModeLabel([string]$Mode) {
    switch ($Mode) { 'native' { 'Nativo' } 'quality' { 'FSR Qualidade' } 'balanced' { 'FSR Equilibrado' } 'performance' { 'FSR Desempenho' } 'ultra performance' { 'FSR Ultra Desemp.' } default { $Mode } }
}

foreach ($p in Get-LfPresets) {
    [void]$ui.PresetRow.Children.Add((New-PresetCard $p 'presetA' $false))
    [void]$ui.PresetRow2.Children.Add((New-PresetCard $p 'presetB' $false))
}

function Get-ActivePresetId {
    if ($script:state.preset) { return [string]$script:state.preset }
    return (Get-LfRecommendedPresetId $script:compat)
}

function Update-PresetSelection {
    $active = Get-ActivePresetId
    $rec = Get-LfRecommendedPresetId $script:compat
    foreach ($pb in $script:presetButtons) {
        $pb.Button.IsChecked = ($pb.Id -eq $active)
        $pb.Badge.Visibility = $(if ($script:compat -and $script:compat.Found -and $pb.Id -eq $rec) { 'Visible' } else { 'Collapsed' })
    }
}

function Set-Preset([string]$Id, [switch]$Quiet) {
    $preset = Get-LfPreset $Id
    if (-not $preset) { return }
    $compat = $script:compat
    if (-not $compat) { $compat = Get-LfCompatProfile $null }
    $fsr = Get-LfFsrStatus $rootDir
    $values = Resolve-LfPresetValues -Preset $preset -Compat $compat -Fsr $fsr -FrameGen ([bool]$script:state.frameGen)
    $backup = "$($P.Settings).antes-do-launcher"
    if ((Test-Path -LiteralPath $P.Settings) -and -not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $P.Settings -Destination $backup }
    Set-LfIniValues -Path $P.Settings -Values $values
    $script:state.preset = $Id
    $script:state.frameRate = $preset.FrameRate
    Write-Options
    Save-State
    Update-PresetSelection
    Load-GfxControls
    Update-Hero
    if (-not $Quiet) {
        $note = ''
        if ($preset.FrameGen -and $script:state.frameGen -and -not $fsr.FrameGen) { $note = ' FSR Frame Gen ausente: baixe na aba Sistema.' }
        Show-Toast ("Perfil $(Get-LfPresetLabel $Id) aplicado.$note") $(if ($note) { 'warn' } else { 'ok' })
    }
}

function Write-Options {
    $budget = [string]$script:state.streamBudget
    if (-not $budget) { $budget = 'auto' }
    Set-LfIniValues -Path $P.Options -Values ([ordered]@{ frame_rate = [string]$script:state.frameRate; stream_budget = $budget }) -Flat
}

# ===========================================================================
# Graficos (ajuste fino)
# ===========================================================================
$gfxRows = @(
    @{ Key = 'resolution'; Label = 'Resolução'; Col = 'A'; Items = @(@('3840×2160', '3840x2160'), @('2560×1440', '2560x1440'), @('1920×1080', '1920x1080'), @('1664×936', '1664x936'), @('1280×720', '1280x720')) }
    @{ Key = 'upscaler'; Label = 'Upscaler'; Col = 'A'; Items = @(@('AMD FSR 3.1', 'fsr'), @('NVIDIA DLSS', 'dlss'), @('Desligado (TAA do jogo)', 'off')) }
    @{ Key = 'upscaler_mode'; Label = 'Modo do upscaler'; Col = 'A'; Items = @(@('Nativo (AA)', 'native'), @('Qualidade', 'quality'), @('Equilibrado', 'balanced'), @('Desempenho', 'performance'), @('Ultra desempenho', 'ultra performance')) }
    @{ Key = 'upscaler_sharpening'; Label = 'Nitidez'; Col = 'A'; Items = @(@('Desligada', 'off'), @('0.1', '0.1'), @('0.2', '0.2'), @('0.3', '0.3'), @('0.4', '0.4'), @('0.5', '0.5'), @('0.6', '0.6')) }
    @{ Key = 'frame_generation'; Label = 'Frame Generation'; Col = 'A'; Items = @(@('Desligado', 'off'), @('2x', '2x')) }
    @{ Key = '@frameRate'; Label = 'Limite de FPS'; Col = 'A'; Items = @(@('60', '60'), @('40', '40'), @('30', '30')) }
    @{ Key = '@displayMode'; Label = 'Modo de tela'; Col = 'A'; Items = @(@('Tela cheia', 'fullscreen'), @('Janela sem borda', 'borderless'), @('Janela', 'windowed')) }
    @{ Key = '@console'; Label = 'Perfil de console'; Col = 'A'; Items = @(@('Automático pela VRAM', 'auto'), @('Xbox Series X', 'series-x'), @('Xbox Series S (4-6 GB)', 'series-s')) }
    @{ Key = 'texture_detail'; Label = 'Detalhe de textura'; Col = 'B'; Items = @(@('Completo', 'full'), @('1 nível abaixo', '1 level down'), @('2 níveis abaixo', '2 levels down')) }
    @{ Key = 'lod_scale'; Label = 'Distância de objetos'; Col = 'B'; Items = @(@('0.25', '0.25'), @('0.5', '0.5'), @('0.75', '0.75'), @('1', '1'), @('1.5', '1.5'), @('2', '2')) }
    @{ Key = 'grass_lod'; Label = 'Distância da grama'; Col = 'B'; Items = @(@('0.25', '0.25'), @('0.5', '0.5'), @('0.75', '0.75'), @('1', '1'), @('1.5', '1.5')) }
    @{ Key = 'directional_shadow_quality'; Label = 'Sombras do sol'; Col = 'B'; Items = @(@('Baixa', 'low'), @('Média', 'medium'), @('Alta', 'high'), @('Ultra', 'ultra')) }
    @{ Key = 'reflection_quality'; Label = 'Reflexos'; Col = 'B'; Items = @(@('Baixa', 'low'), @('Média', 'medium'), @('Alta', 'high'), @('Ultra', 'ultra')) }
    @{ Key = '@streamBudget'; Label = 'Orçamento de streaming'; Col = 'B'; Items = @(@('Automático pela VRAM', 'auto'), @('2000 MB', '2000'), @('2400 MB', '2400'), @('3000 MB', '3000'), @('3500 MB', '3500'), @('4500 MB', '4500'), @('Padrão do jogo', 'default')) }
    @{ Key = '@giStrength'; Label = 'Iluminação GI (sem RT)'; Col = 'B'; Items = @(@('0.70 (escura)', '0.70'), @('0.85 (padrão)', '0.85'), @('0.95 (clara)', '0.95'), @('Desligada', 'off')) }
)
$script:gfxCombos = @{}
foreach ($row in $gfxRows) {
    $g = New-Object System.Windows.Controls.Grid
    $g.Margin = '0,5'
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = '*'
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = '190'
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2)
    $l = New-Text $row.Label 13 $BrText
    [void]$g.Children.Add($l)
    $cb = New-Object System.Windows.Controls.ComboBox
    foreach ($it in $row.Items) {
        $ci = New-Object System.Windows.Controls.ComboBoxItem
        $ci.Content = $it[0]; $ci.Tag = $it[1]
        [void]$cb.Items.Add($ci)
    }
    [System.Windows.Controls.Grid]::SetColumn($cb, 1)
    [void]$g.Children.Add($cb)
    $script:gfxCombos[$row.Key] = $cb
    if ($row.Col -eq 'A') { [void]$ui.GfxColA.Children.Add($g) } else { [void]$ui.GfxColB.Children.Add($g) }
}

function Select-Combo($Combo, [string]$Value) {
    foreach ($it in $Combo.Items) { if ([string]$it.Tag -eq $Value) { $Combo.SelectedItem = $it; return } }
    if ($Value) {
        $ci = New-Object System.Windows.Controls.ComboBoxItem
        $ci.Content = "$Value (atual)"; $ci.Tag = $Value
        [void]$Combo.Items.Add($ci); $Combo.SelectedItem = $ci
    } elseif ($Combo.Items.Count) { $Combo.SelectedIndex = 0 }
}

function Load-GfxControls {
    $ini = Read-LfIni $P.Settings
    $defaults = @{}
    $preset = Get-LfPreset (Get-ActivePresetId)
    if ($preset) {
        $c = $script:compat; if (-not $c) { $c = Get-LfCompatProfile $null }
        $defaults = Resolve-LfPresetValues -Preset $preset -Compat $c -Fsr (Get-LfFsrStatus $rootDir) -FrameGen ([bool]$script:state.frameGen)
    }
    foreach ($row in $gfxRows) {
        $key = $row.Key
        if ($key.StartsWith('@')) { $v = [string]$script:state[$key.Substring(1)] }
        elseif ($ini.Contains($key)) { $v = [string]$ini[$key] }
        elseif ($defaults.Contains($key)) { $v = [string]$defaults[$key] }
        else { $v = '' }
        if ($key -eq 'upscaler_sharpening' -and $v -eq '0') { $v = 'off' }
        Select-Combo $script:gfxCombos[$key] $v
    }
    $ui.ChkFg.IsChecked = [bool]$script:state.frameGen
}

$ui.BtnGfxSave.Add_Click({
    $settings = [ordered]@{}
    foreach ($row in $gfxRows) {
        $it = $script:gfxCombos[$row.Key].SelectedItem
        if (-not $it) { continue }
        $v = [string]$it.Tag
        if ($row.Key.StartsWith('@')) { $script:state[$row.Key.Substring(1)] = $v } else { $settings[$row.Key] = $v }
    }
    if ($settings['frame_generation'] -eq '2x') { $settings['frame_generator'] = 'fsr' }
    $script:state.frameGen = ($settings['frame_generation'] -eq '2x')
    Set-LfIniValues -Path $P.Settings -Values $settings
    Write-Options
    Save-State
    $ui.ChkFg.IsChecked = [bool]$script:state.frameGen
    Update-Hero
    Show-Toast 'Configurações salvas. Valem no próximo início.'
})
$ui.BtnGfxReset.Add_Click({
    $script:state.console = 'auto'; $script:state.streamBudget = 'auto'; $script:state.giStrength = '0.85'
    $script:state.displayMode = 'fullscreen'; $script:state.frameGen = $true
    Set-Preset (Get-LfRecommendedPresetId $script:compat)
})

# ===========================================================================
# GPU / Compatibilidade
# ===========================================================================
function Get-DxrText([int]$Tier) {
    if ($Tier -le 0) { return 'Não suportado' }
    return ('Tier {0}.{1}' -f [math]::Floor($Tier / 10), ($Tier % 10))
}

function Add-FeatureRow([string]$Name, [string]$Value, [string]$State, [string]$Meaning) {
    $g = New-Object System.Windows.Controls.Grid
    $g.Margin = '0,6'
    foreach ($w in '170', '150', '*') { $c = New-Object System.Windows.Controls.ColumnDefinition; $c.Width = $w; $g.ColumnDefinitions.Add($c) }
    [void]$g.Children.Add((New-Text $Name 12.5 $BrText 'SemiBold'))
    $brush = switch ($State) { 'ok' { $BrOk } 'warn' { $BrWarn } 'err' { $BrErr } default { $BrMuted } }
    $glyph = switch ($State) { 'ok' { [string][char]0xE73E } 'warn' { [string][char]0xE7BA } 'err' { [string][char]0xE711 } default { [string][char]0xE946 } }
    $chip = New-Chip $Value $brush $glyph
    $chip.Margin = '0'; $chip.HorizontalAlignment = 'Left'
    [System.Windows.Controls.Grid]::SetColumn($chip, 1)
    [void]$g.Children.Add($chip)
    $m = New-Text $Meaning 11.5 $BrMuted
    $m.TextWrapping = 'Wrap'
    [System.Windows.Controls.Grid]::SetColumn($m, 2)
    [void]$g.Children.Add($m)
    [void]$ui.FeatureList.Children.Add($g)
}

function Add-Bullet($Panel, [string]$Glyph, $Brush, [string]$Text) {
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'; $sp.Margin = '0,4'
    $i = New-Icon $Glyph $Brush 12; $i.Margin = '0,1,10,0'; $i.VerticalAlignment = 'Top'
    [void]$sp.Children.Add($i)
    $t = New-Text $Text 12.5 $BrText
    $t.TextWrapping = 'Wrap'; $t.MaxWidth = 330
    [void]$sp.Children.Add($t)
    [void]$Panel.Children.Add($sp)
}

function Update-GpuUi {
    $c = $script:compat
    if (-not $c) { return }
    $ui.Detecting.Visibility = 'Collapsed'
    $vram = $(if ($c.VramMB -gt 0) { '{0:N1} GB' -f ($c.VramMB / 1024) } else { '? GB' })
    $meta = "$($c.Vendor) · $($c.Family) · $vram VRAM · $($c.RamGB) GB RAM"
    if ($c.Driver) { $meta += " · driver $($c.Driver)" }
    $ui.GpuName.Text = $c.Name; $ui.GpuMeta.Text = $meta
    $ui.CGpuName.Text = $c.Name; $ui.CGpuMeta.Text = $meta
    $ui.SideGpuName.Text = $c.Name
    $modeShort = switch ($c.Mode) { 'nativo' { 'Modo nativo' } 'hibrido' { 'Modo híbrido' } default { 'Modo compatibilidade' } }
    $ui.SideGpuMode.Text = $modeShort
    $ui.SideGpuDot.Fill = $(if (-not $c.Found) { $BrErr } elseif ($c.Warnings.Count -and -not $c.Measured) { $BrWarn } else { $BrOk })
    $ui.CMode.Text = Get-LfModeText $c.Mode

    $ui.GpuChips.Children.Clear()
    $meshOn = Test-LfMeshEmuWanted $script:state $c
    [void]$ui.GpuChips.Children.Add((New-Chip $(if ($c.MeshNative) { 'Mesh Shaders nativos' } else { 'Mesh Shaders: MeshEmu' }) $(if ($c.MeshNative) { $BrOk } else { $BrCyan }) $(if ($c.MeshNative) { [string][char]0xE73E } else { [string][char]0xE950 })))
    [void]$ui.GpuChips.Children.Add((New-Chip $(if ($c.DxrTier -ge 11) { 'DXR 1.1' } else { 'GI sem RT' }) $(if ($c.DxrTier -ge 11) { $BrOk } else { $BrCyan }) $(if ($c.DxrTier -ge 11) { [string][char]0xE73E } else { [string][char]0xE706 })))
    [void]$ui.GpuChips.Children.Add((New-Chip ("Preset: " + (Get-LfPresetLabel (Get-LfRecommendedPresetId $c))) $BrCyan ([string][char]0xE734)))
    if (-not $c.Measured) { [void]$ui.GpuChips.Children.Add((New-Chip 'estimado' $BrWarn ([string][char]0xE7BA))) }

    $ui.FeatureList.Children.Clear()
    if ($c.Measured) {
        Add-FeatureRow 'Mesh Shaders' $(if ($c.MeshNative) { 'Nativo' } else { 'Ausente' }) $(if ($c.MeshNative) { 'ok' } else { 'info' }) $(if ($c.MeshNative) { 'O jogo desenha direto na GPU; MeshEmu não é necessário.' } else { 'MeshEmu converte para compute + vértices (custa FPS, mas roda).' })
        $bv = $(if ($null -eq $c.Barycentrics) { 'Desconhecido' } elseif ($c.Barycentrics) { 'Suportado' } else { 'Ausente' })
        Add-FeatureRow 'SV_Barycentrics' $bv $(if ($c.Barycentrics) { 'ok' } elseif ($null -eq $c.Barycentrics) { 'info' } else { 'warn' }) 'Usado por shaders de pixel traduzidos; sem ele podem surgir artefatos.'
        Add-FeatureRow 'Ray Tracing (DXR)' (Get-DxrText $c.DxrTier) $(if ($c.DxrTier -ge 11) { 'ok' } else { 'info' }) $(if ($c.DxrTier -ge 11) { 'Iluminação por RT do jogo disponível.' } else { 'Iluminação global por compute (LARP_RDNA1_AMBIENT).' })
        Add-FeatureRow 'Shader Model' $(if ($c.ShaderModel) { $c.ShaderModel } else { '?' }) $(if ($c.ShaderModel -and [version]$c.ShaderModel -ge [version]'6.6') { 'ok' } else { 'err' }) 'O Larp-Fall precisa de SM 6.6.'
    } else {
        Add-FeatureRow 'Consulta D3D12' 'Indisponível' 'warn' 'Valores estimados pelo nome da placa. Tente "Detectar novamente".'
    }
    Add-FeatureRow 'VRAM dedicada' $vram $(if ($c.VramMB -ge 7800) { 'ok' } elseif ($c.VramMB -ge 5800) { 'info' } else { 'warn' }) ("Faixa $($c.VramTier): orçamento de streaming " + (Get-LfStreamBudget $script:state $c) + ', console ' + (Get-LfConsole $script:state $c) + '.')

    $ui.ApplyList.Children.Clear()
    $ok = [string][char]0xE73E; $no = [string][char]0xE711
    Add-Bullet $ui.ApplyList $(if ($meshOn) { $ok } else { $no }) $(if ($meshOn) { $BrCyan } else { $BrMuted }) $(if ($meshOn) { 'MeshEmu ligado (proxy d3d12.dll + lote seguro, zero árvores explodidas).' } else { 'MeshEmu desligado: Mesh Shaders vão direto para o hardware.' })
    Add-Bullet $ui.ApplyList $(if ($c.RtFallback) { $ok } else { $no }) $(if ($c.RtFallback) { $BrCyan } else { $BrMuted }) $(if ($c.RtFallback) { 'Iluminação global sem RT + shaders de substituição pré-RDNA 2.' } else { 'Iluminação por ray tracing do próprio jogo.' })
    if ($c.Vendor -eq 'AMD') { Add-Bullet $ui.ApplyList $ok $BrCyan $(if ($c.Mode -eq 'nativo') { 'AMD: Anti-Lag 2.' } else { 'AMD pré-RDNA 2: NO_LIVE_QUADS, heap não uniforme e Anti-Lag 2.' }) }
    if ($c.Vendor -eq 'NVIDIA') { Add-Bullet $ui.ApplyList $ok $BrCyan 'NVIDIA: sem ajustes de AMD. Dica: cache de shaders 2 GB (aba Sistema).' }
    $kept = (Get-LfVramPolicy $c.VramTier).KeptMips
    Add-Bullet $ui.ApplyList $ok $BrCyan ("Streaming: " + (Get-LfStreamBudget $script:state $c) + " MB" + $(if ($kept) { ", mips mantidos $kept MB" } else { '' }) + '.')

    $ui.WarnList.Children.Clear()
    foreach ($w in $c.Warnings) { Add-Bullet $ui.WarnList ([string][char]0xE7BA) $BrWarn $w }
    $ui.BtnGpuPref.Visibility = $(if ($c.HybridLaptop) { 'Visible' } else { 'Collapsed' })

    switch ([string]$script:state.meshEmu) { 'on' { $ui.MeshOn.IsChecked = $true } 'off' { $ui.MeshOff.IsChecked = $true } default { $ui.MeshAuto.IsChecked = $true } }
    $script:nvTile.Visibility = $(if ($c.Vendor -eq 'NVIDIA') { 'Visible' } else { 'Collapsed' })
    $ui.ChkMfg.IsEnabled = ($c.Vendor -eq 'NVIDIA')
    Update-PresetSelection
    Update-Hero
    Update-Status
}

function Set-ProbeResult($Probe) {
    $script:probe = $Probe
    $script:compat = Get-LfCompatProfile $Probe
    $script:state.gpu = $Probe
    Save-State
    Update-GpuUi
}

function ConvertFrom-ProbeJson([string]$Json) {
    $o = $Json | ConvertFrom-Json
    [pscustomobject]@{
        Source = $o.Source; Driver = $o.Driver; RamGB = $o.RamGB; Threads = $o.Threads; When = $o.When
        Adapters = @($o.Adapters)
    }
}

function Start-GpuProbe {
    $ui.Detecting.Visibility = 'Visible'
    $script:probeStarted = Get-Date
    $script:jobs.probe = Start-Job -ArgumentList (Join-Path $binDir 'LarpFall.Core.psm1') -ScriptBlock {
        param($mod)
        Import-Module $mod
        Invoke-LfGpuProbe | ConvertTo-Json -Depth 6 -Compress
    }
}

# Cache da ultima deteccao: a interface abre na hora; a nova deteccao roda ao fundo.
if ($script:state.gpu -and $script:state.gpu.Adapters) {
    $cached = $script:state.gpu
    $script:probe = [pscustomobject]@{
        Source = $cached.Source; Driver = $cached.Driver; RamGB = $cached.RamGB; Threads = $cached.Threads
        Adapters = @($cached.Adapters | ForEach-Object { [pscustomobject]$_ })
    }
    $script:compat = Get-LfCompatProfile $script:probe
}

$ui.BtnRedetect.Add_Click({ Start-GpuProbe; Show-Toast 'Detectando a GPU…' 'info' })
$ui.BtnGpuPref.Add_Click({
    try { Set-LfGpuPreference $P.Larp; Show-Toast 'larp.exe vai usar a GPU de alto desempenho (Configurações de gráficos do Windows).' }
    catch { Show-Toast "Não foi possível gravar a preferência: $($_.Exception.Message)" 'err' }
})
$ui.BtnCopyReport.Add_Click({
    $c = $script:compat
    $lines = @("Larp-Fall Launcher $(Get-LfVersion)", "GPU: $($c.Name) ($($c.Vendor) / $($c.Family))", "VRAM: $($c.VramMB) MB | RAM: $($c.RamGB) GB | Driver: $($c.Driver)",
        "Mesh Shaders: $($c.MeshNative) | Barycentrics: $($c.Barycentrics) | DXR: $($c.DxrTier) | SM: $($c.ShaderModel) | Medido: $($c.Measured)",
        "Modo: $($c.Mode) | MeshEmu: $(Test-LfMeshEmuWanted $script:state $c) | Preset: $(Get-ActivePresetId)") + @($c.Warnings | ForEach-Object { "! $_" })
    [System.Windows.Clipboard]::SetText(($lines -join "`r`n"))
    Show-Toast 'Relatório copiado. Cole na issue do GitHub.'
})
foreach ($radio in @($ui.MeshAuto, $ui.MeshOn, $ui.MeshOff)) {
    $radio.Add_Click({
        param($s, $e)
        $val = [string]$s.Tag
        $script:state.meshEmu = $val
        Save-State
        Update-GpuUi
        Show-Toast $(switch ($val) { 'on' { 'MeshEmu fica sempre ligado.' } 'off' { 'MeshEmu desligado. Use só em GPUs com Mesh Shaders nativos.' } default { 'MeshEmu automático pela GPU.' } }) $(if ($val -eq 'off' -and $script:compat -and -not $script:compat.MeshNative) { 'warn' } else { 'ok' })
    })
}

# ===========================================================================
# Jogar
# ===========================================================================
function Get-GameDir {
    $d = [string]$script:state.gameDir
    if (-not (Test-LfGameDir $d) -and (Test-Path -LiteralPath $P.GameFile)) { $d = ([string](Get-Content -LiteralPath $P.GameFile -TotalCount 1)).Trim() }
    if (Test-LfGameDir $d) { return $d }
    return ''
}

function Set-GameDir([string]$Dir) {
    $script:state.gameDir = $Dir
    Write-LfText $P.GameFile $Dir
    Save-State
    Update-Hero; Update-Status
}

function Update-Hero {
    $game = Get-GameDir
    $c = $script:compat
    if ($game) {
        $ui.HeroEyebrow.Text = 'PRONTO PARA JOGAR'
        $ui.HeroTitle.Text = 'Tudo pronto.'
        $ui.HeroPath.Text = $game
        $ui.BtnPlay.IsEnabled = $true
    } else {
        $ui.HeroEyebrow.Text = 'PRIMEIRO PASSO'
        $ui.HeroTitle.Text = 'Localize o jogo.'
        $ui.HeroPath.Text = 'Clique em "Pasta do jogo" e escolha game_scarlett_master.exe.'
        $ui.BtnPlay.IsEnabled = $false
    }
    $ui.HeroChips.Children.Clear()
    [void]$ui.HeroChips.Children.Add((New-Chip (Get-LfPresetLabel (Get-ActivePresetId)) $BrCyan ([string][char]0xE7F4)))
    if ($c) {
        $console = Get-LfConsole $script:state $c
        [void]$ui.HeroChips.Children.Add((New-Chip $(if ($console -eq 'series-s') { 'Xbox Series S' } else { 'Xbox Series X' }) $BrCyan ([string][char]0xE7FC)))
        $mesh = Test-LfMeshEmuWanted $script:state $c
        [void]$ui.HeroChips.Children.Add((New-Chip $(if ($mesh) { 'MeshEmu ligado' } else { 'Mesh nativo' }) $BrCyan ([string][char]0xE950)))
    }
    [void]$ui.HeroChips.Children.Add((New-Chip "$($script:state.frameRate) FPS" $BrCyan ([string][char]0xEC4A)))
}

function Add-Status([string]$Text, [string]$State) {
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'; $sp.Margin = '0,3.5'
    $e = New-Object System.Windows.Shapes.Ellipse
    $e.Width = 8; $e.Height = 8; $e.Margin = '0,0,10,0'
    $e.Fill = switch ($State) { 'ok' { $BrOk } 'warn' { $BrWarn } default { $BrErr } }
    [void]$sp.Children.Add($e)
    [void]$sp.Children.Add((New-Text $Text 12.5 $BrText))
    [void]$ui.StatusList.Children.Add($sp)
}

function Update-Status {
    $ui.StatusList.Children.Clear()
    if (Get-GameDir) { Add-Status 'Jogo localizado' 'ok' } else { Add-Status 'Selecione game_scarlett_master.exe' 'warn' }
    $core = (Test-Path -LiteralPath $P.Larp) -and (Test-Path -LiteralPath (Join-Path $binDir 'D3D12\D3D12Core.dll'))
    if ($core) { Add-Status 'Núcleo larp.exe + Agility SDK' 'ok' } else { Add-Status 'Binários ausentes em bin\' 'err' }
    $c = $script:compat
    $needMesh = $(if ($c) { Test-LfMeshEmuWanted $script:state $c } else { $true })
    if (Get-LfMeshEmuInstalled $rootDir) { Add-Status $(if ($needMesh) { 'MeshEmu v10/v11 pronto' } else { 'MeshEmu instalado (em espera)' }) 'ok' }
    elseif ($needMesh) { Add-Status 'MeshEmu ausente: reextraia o pacote' 'err' }
    else { Add-Status 'MeshEmu dispensável nesta GPU' 'ok' }
    $fsr = Get-LfFsrStatus $rootDir
    if ($fsr.FrameGen) { Add-Status 'AMD FSR 3.1.6 + Frame Gen' 'ok' } elseif ($fsr.Upscaler) { Add-Status 'FSR sem Frame Gen (aba Sistema)' 'warn' } else { Add-Status 'FSR 3.1.6 ausente (aba Sistema)' 'warn' }
    $av = Get-LfAntivirus
    if ($av.Count) { Add-Status "$($av -join ', ') ativo: crie exclusão" 'warn' } else { Add-Status 'Nenhum antivírus conflitante' 'ok' }
}

$ui.BtnBrowse.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Selecione game_scarlett_master.exe'
    $dlg.Filter = 'Executável do jogo|game_scarlett_master.exe|Executáveis (*.exe)|*.exe'
    if ($dlg.ShowDialog($window)) {
        $dir = Split-Path -Parent $dlg.FileName
        if (Test-LfGameDir $dir) { Set-GameDir $dir; Show-Toast 'Pasta do jogo salva.' }
        else { Show-Toast 'Esse arquivo não é o game_scarlett_master.exe.' 'err' }
    }
})

$ui.ChkFg.Add_Click({
    $script:state.frameGen = [bool]$ui.ChkFg.IsChecked
    $fsr = Get-LfFsrStatus $rootDir
    $v = $(if ($script:state.frameGen -and $fsr.FrameGen) { '2x' } else { 'off' })
    $vals = [ordered]@{ frame_generation = $v }
    if ($v -eq '2x') { $vals['frame_generator'] = 'fsr' }
    Set-LfIniValues -Path $P.Settings -Values $vals
    Save-State
    Load-GfxControls
    if ($script:state.frameGen -and -not $fsr.FrameGen) { Show-Toast 'Frame Gen precisa do pacote FSR 3.1.6 (aba Sistema).' 'warn' }
    else { Show-Toast "Frame Generation: $(if ($v -eq '2x') { 'ligado (2x)' } else { 'desligado' })." }
})
$ui.ChkIntro.Add_Click({ $script:state.intro = [bool]$ui.ChkIntro.IsChecked; Save-State })

$ui.BtnPlay.Add_Click({
    $game = Get-GameDir
    if (-not $game) { Show-Toast 'Selecione primeiro o game_scarlett_master.exe.' 'warn'; return }
    if (-not $script:state.preset) { Set-Preset (Get-LfRecommendedPresetId $script:compat) -Quiet }
    $av = Get-LfAntivirus
    if ($av.Count -and -not (Ask "$($av -join ', ') está ativo. Sem uma exclusão para a pasta do Larp-Fall a primeira compilação de shaders pode congelar.`n`nJogar mesmo assim?" 'Antivírus')) { return }
    Save-State
    $args_ = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$(Join-Path $binDir 'launch.ps1')`"")
    if ($script:state.intro) { $args_ += '-Intro' }
    Start-Process -FilePath 'powershell.exe' -ArgumentList $args_ -WorkingDirectory $rootDir
    Show-Toast 'Iniciando o Larp-Fall… A primeira vez compila shaders por alguns minutos.' 'info'
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(2.5)
    $timer.Add_Tick({ $this.Stop(); $window.WindowState = 'Minimized' })
    $timer.Start()
})
$ui.SupportBanner.Add_Click({ Show-Page 'support' })

# ===========================================================================
# Sistema
# ===========================================================================
function New-ActionTile([string]$Glyph, [string]$Title, [string]$Sub, [scriptblock]$OnClick) {
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $window.FindResource('Tile')
    $b.Margin = '0,0,12,12'
    $g = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = 'Auto'
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = '*'
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2)
    $ib = New-Object System.Windows.Controls.Border
    $ib.Width = 38; $ib.Height = 38; $ib.CornerRadius = 10; $ib.Background = New-Brush '#18233A'
    $ic = New-Icon $Glyph $BrCyan 16; $ic.HorizontalAlignment = 'Center'
    $ib.Child = $ic
    [void]$g.Children.Add($ib)
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = '14,0,0,0'; $sp.VerticalAlignment = 'Center'
    [void]$sp.Children.Add((New-Text $Title 13 $BrText 'SemiBold'))
    $s = New-Text $Sub 11.5 $BrMuted; $s.TextWrapping = 'Wrap'
    [void]$sp.Children.Add($s)
    [System.Windows.Controls.Grid]::SetColumn($sp, 1)
    [void]$g.Children.Add($sp)
    $b.Content = $g
    $b.Add_Click($OnClick)
    [void]$ui.TileGrid.Children.Add($b)
    return $b
}

$script:fsrTile = New-ActionTile ([string][char]0xE896) 'Baixar / atualizar FSR 3.1.6' 'Upscaler + Frame Gen da release oficial.' {
    if ($script:jobs.fsr) { return }
    $script:fsrTile.IsEnabled = $false
    Show-Toast 'Baixando o FSR 3.1.6 da release do Larp-Fall…' 'info'
    $script:jobs.fsr = Start-Job -ArgumentList $apiLatest, $P.Fsr -ScriptBlock {
        param($api, $dest)
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $ProgressPreference = 'SilentlyContinue'
        $rel = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'Larp-Fall-Launcher' }
        $assets = @($rel.assets | Where-Object { $_.name -match 'FSR3-(Upscaler|FrameGen)\.zip$' })
        if ($assets.Count -lt 2) { throw 'Pacotes FSR 3.1.6 não encontrados na release.' }
        $tmp = Join-Path $env:TEMP ('larp-fall-fsr-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force $tmp, $dest | Out-Null
        try {
            foreach ($a in $assets) {
                $zip = Join-Path $tmp $a.name
                Invoke-WebRequest -Uri $a.browser_download_url -OutFile $zip -UseBasicParsing
                Expand-Archive -Path $zip -DestinationPath $dest -Force
            }
        } finally { Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
        'ok'
    }
}
New-ActionTile ([string][char]0xEA18) 'Exclusão no Windows Defender' 'Evita varredura no cache de shaders (admin).' {
    $bat = Join-Path $rootDir '2b-Optional-Defender-Exclusion-RunAsAdmin.bat'
    try {
        if (Test-Path -LiteralPath $bat) { Start-Process -FilePath $bat -WorkingDirectory $rootDir -Verb RunAs }
        else { Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile', '-Command', "Add-MpPreference -ExclusionPath '$rootDir'" }
    } catch { Show-Toast 'Operação cancelada.' 'warn' }
} | Out-Null
New-ActionTile ([string][char]0xE9D9) 'ZIP de diagnóstico' 'Logs, settings e relatório da GPU, sem seu nome de usuário.' {
    try {
        $zip = New-LfDiagnosticZip $rootDir $script:compat
        Start-Process explorer.exe "/select,`"$zip`""
        Show-Toast "Diagnóstico salvo: $(Split-Path -Leaf $zip)"
    } catch { Show-Toast "Falha ao gerar o ZIP: $($_.Exception.Message)" 'err' }
} | Out-Null
New-ActionTile ([string][char]0xE8A5) 'Abrir log do jogo' 'logs\play.log da última sessão.' {
    if (Test-Path -LiteralPath $P.PlayLog) { Start-Process notepad.exe $P.PlayLog } else { Show-Toast 'Nenhum log ainda. Jogue uma vez primeiro.' 'warn' }
} | Out-Null
New-ActionTile ([string][char]0xE8B7) 'Abrir saves e configurações' 'Pasta data\ (faça backup antes de atualizar).' {
    New-Item -ItemType Directory -Force $P.Data | Out-Null; Start-Process explorer.exe $P.Data
} | Out-Null
New-ActionTile ([string][char]0xE74D) 'Limpar cache de shaders' 'Resolve corrupção; a próxima abertura recompila.' {
    if (-not (Test-Path -LiteralPath $P.Cache)) { Show-Toast 'O cache já está vazio.' 'info'; return }
    if (Ask "Apagar a pasta cache\?`n`nA próxima abertura do jogo vai recompilar todos os shaders (pode levar vários minutos). Saves não são afetados." 'Limpar cache') {
        try { Remove-Item -LiteralPath $P.Cache -Recurse -Force; Show-Toast 'Cache de shaders apagado.' }
        catch { Show-Toast "Não foi possível apagar: $($_.Exception.Message)" 'err' }
    }
} | Out-Null
New-ActionTile ([string][char]0xE895) 'Verificar atualizações' 'Compara com a última release do GitHub.' { Start-UpdateCheck -Manual } | Out-Null
$script:nvTile = New-ActionTile ([string][char]0xE950) 'Cache de shaders NVIDIA 2 GB' 'larp.exe nv-profile --mb 2048 (admin). Menos travadas.' {
    try { Start-Process -FilePath $P.Larp -ArgumentList 'nv-profile', '--mb', '2048' -Verb RunAs -WorkingDirectory $binDir; Show-Toast 'Perfil NVIDIA aplicado. Reinicie o jogo.' }
    catch { Show-Toast 'Operação cancelada.' 'warn' }
}

$keys = @(@('F10', 'Menu gráfico ao vivo: upscaler, Frame Gen, nitidez'), @('F9', 'Telemetria: FPS, GPU ms, VRAM'), @('F7', 'Câmera em primeira pessoa'), @('Alt+Enter', 'Alterna tela cheia'))
$i = 0
foreach ($k in $keys) {
    $rd = New-Object System.Windows.Controls.RowDefinition; $rd.Height = 'Auto'; $ui.Keys.RowDefinitions.Add($rd)
    if ($i -eq 0) { foreach ($w in '86', '*') { $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = $w; $ui.Keys.ColumnDefinitions.Add($cd) } }
    $kb = New-Object System.Windows.Controls.Border
    $kb.Background = $BrChip; $kb.BorderBrush = $BrLine; $kb.BorderThickness = '1,1,1,2'; $kb.CornerRadius = 6; $kb.Padding = '8,2'
    $kb.HorizontalAlignment = 'Left'; $kb.Margin = '0,5'
    $kt = New-Text $k[0] 11.5 $BrText 'SemiBold'; $kt.FontFamily = $FontMono
    $kb.Child = $kt
    [System.Windows.Controls.Grid]::SetRow($kb, $i)
    [void]$ui.Keys.Children.Add($kb)
    $d = New-Text $k[1] 12 $BrMuted; $d.TextWrapping = 'Wrap'
    [System.Windows.Controls.Grid]::SetRow($d, $i); [System.Windows.Controls.Grid]::SetColumn($d, 1)
    [void]$ui.Keys.Children.Add($d)
    $i++
}

foreach ($box in @($ui.ChkDred, $ui.ChkHdr, $ui.ChkMfg)) {
    $box.IsChecked = [bool]$script:state[[string]$box.Tag]
    $box.Add_Click({ param($s, $e) $script:state[[string]$s.Tag] = [bool]$s.IsChecked; Save-State })
}
$ui.ChkIntro.IsChecked = [bool]$script:state.intro

# ===========================================================================
# Atualizacoes e jobs de fundo
# ===========================================================================
function Start-UpdateCheck([switch]$Manual) {
    if ($script:jobs.update) { return }
    $script:updateManual = [bool]$Manual
    $script:jobs.update = Start-Job -ArgumentList $apiLatest -ScriptBlock {
        param($api)
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $r = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'Larp-Fall-Launcher' } -TimeoutSec 8
        "$($r.tag_name)|$($r.html_url)"
    }
}

$poll = New-Object System.Windows.Threading.DispatcherTimer
$poll.Interval = [TimeSpan]::FromMilliseconds(300)
$poll.Add_Tick({
    foreach ($name in @($script:jobs.Keys)) {
        $job = $script:jobs[$name]
        if (-not $job) { continue }
        $timedOut = ($name -eq 'probe' -and ((Get-Date) - $script:probeStarted).TotalSeconds -gt 25)
        if ($job.State -eq 'Running' -and -not $timedOut) { continue }
        $out = $null; $err = $null
        try { $out = Receive-Job $job -ErrorAction Stop } catch { $err = $_.Exception.Message }
        if ($job.State -eq 'Failed' -and -not $err) { $err = [string]$job.ChildJobs[0].JobStateInfo.Reason.Message }
        Remove-Job $job -Force -ErrorAction SilentlyContinue
        $script:jobs.Remove($name)
        switch ($name) {
            'probe' {
                if ($timedOut) { $err = 'tempo esgotado' }
                if (-not $err -and $out) {
                    try { Set-ProbeResult (ConvertFrom-ProbeJson ([string]($out | Select-Object -Last 1))) } catch { $err = $_.Exception.Message }
                }
                if ($err) {
                    $ui.Detecting.Visibility = 'Collapsed'
                    if (-not $script:compat) { $script:compat = Get-LfCompatProfile $null; Update-GpuUi }
                    Show-Toast "Não consegui consultar a GPU ($err). Usando o perfil seguro." 'warn'
                }
            }
            'update' {
                if ($err -or -not $out) { if ($script:updateManual) { Show-Toast 'Sem conexão com o GitHub agora.' 'warn' }; continue }
                $tag, $url = ([string]($out | Select-Object -Last 1)) -split '\|', 2
                $latest = $null
                if ($tag -match '(\d+\.\d+\.\d+)') { $latest = [version]$Matches[1] }
                if ($latest -and $latest -gt [version](Get-LfVersion)) {
                    $script:updateUrl = $url
                    $ui.UpdateText.Text = "Nova versão $tag"
                    $ui.UpdateBadge.Visibility = 'Visible'
                    if ($script:updateManual) { Show-Toast "Disponível: $tag." 'info' }
                } elseif ($script:updateManual) { Show-Toast "Você está na versão mais recente ($(Get-LfVersion))." }
            }
            'fsr' {
                $script:fsrTile.IsEnabled = $true
                if ($err) { Show-Toast "Falha no download do FSR: $err" 'err' }
                else {
                    Show-Toast 'AMD FSR 3.1.6 instalado em bin\fsr.'
                    if ($script:state.preset) { Set-Preset ([string]$script:state.preset) -Quiet }
                    Update-Status
                }
            }
        }
    }
})

$ui.UpdateBadge.Add_Click({ if ($script:updateUrl) { Start-Process $script:updateUrl } })

# ===========================================================================
# Apoio
# ===========================================================================
$donate = Read-LfDonateConfig $rootDir
if ($donate.Qr) {
    try {
        $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
        $bmp.BeginInit(); $bmp.CacheOption = 'OnLoad'; $bmp.UriSource = New-Object Uri $donate.Qr; $bmp.EndInit()
        $ui.QrImage.Source = $bmp
        $ui.QrMissing.Visibility = 'Collapsed'
    } catch { }
}
if ($donate.Text) { $ui.SupportText.Text = $donate.Text }
$ui.BtnCopyPix.Visibility = $(if ($donate.Pix) { 'Visible' } else { 'Collapsed' })
$ui.BtnDonateLink.Visibility = $(if ($donate.Link) { 'Visible' } else { 'Collapsed' })
$ui.BtnCopyPix.Add_Click({ [System.Windows.Clipboard]::SetText($donate.Pix); Show-Toast 'Pix copiado. Valeu demais pelo apoio!' })
$ui.BtnDonateLink.Add_Click({ Start-Process $donate.Link })
$ui.BtnStar.Add_Click({ Start-Process $repoUrl })

# ===========================================================================
# Janela
# ===========================================================================
$ui.BtnClose.Add_Click({ $window.Close() })
$ui.BtnMin.Add_Click({ $window.WindowState = 'Minimized' })
$ui.SideGitHub.Add_Click({ Start-Process $repoUrl })
$ui.SideVersion.Text = "Launcher $(Get-LfVersion)"

Add-Type -Namespace LarpFall -Name Dwm -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("dwmapi.dll")]
public static extern int DwmSetWindowAttribute(System.IntPtr hwnd, int attr, ref int value, int size);
'@ -ErrorAction SilentlyContinue
$window.Add_SourceInitialized({
    try {
        $h = (New-Object System.Windows.Interop.WindowInteropHelper $window).Handle
        $one = 1; $round = 2
        [void][LarpFall.Dwm]::DwmSetWindowAttribute($h, 20, [ref]$one, 4)    # modo escuro na moldura
        [void][LarpFall.Dwm]::DwmSetWindowAttribute($h, 33, [ref]$round, 4)  # cantos arredondados (Windows 11)
    } catch { }
})

function Start-Ambient {
    if (-not $script:motion) { return }
    $tp = [System.Windows.Media.TranslateTransform]
    Start-Anim $ui.BlobA.RenderTransform $tp::XProperty 140 9000 0 -Forever -Reverse
    Start-Anim $ui.BlobA.RenderTransform $tp::YProperty 40 11000 0 -Forever -Reverse
    Start-Anim $ui.BlobB.RenderTransform $tp::XProperty -160 12000 0 -Forever -Reverse
    Start-Anim $ui.BlobB.RenderTransform $tp::YProperty -50 9500 0 -Forever -Reverse
    Start-Anim $ui.BlobC.RenderTransform $tp::XProperty 120 10500 -60 -Forever -Reverse
    Start-Anim $ui.PlayGlow ([System.Windows.UIElement]::OpacityProperty) 0.85 1600 0.35 -Forever -Reverse
    Start-Anim $ui.Spinner.RenderTransform ([System.Windows.Media.RotateTransform]::AngleProperty) 360 900 0 -Forever -Linear
}

$window.Add_Loaded({
    Start-Ambient
    if ($script:motion) {
        Start-Anim $ui.PagePlay ([System.Windows.UIElement]::OpacityProperty) 1 420 0
        Start-Anim $ui.PagePlay.RenderTransform ([System.Windows.Media.TranslateTransform]::YProperty) 0 520 22
    }
    $poll.Start()
    Start-GpuProbe
    Start-UpdateCheck
})
$window.Add_Closing({
    $poll.Stop()
    foreach ($j in @($script:jobs.Values)) { if ($j) { Stop-Job $j -ErrorAction SilentlyContinue; Remove-Job $j -Force -ErrorAction SilentlyContinue } }
})

# Estado inicial
if (-not (Get-GameDir)) {
    $found = Find-LfGameDir $rootDir
    if ($found) { Set-GameDir $found }
}
if ($script:compat) { Update-GpuUi } else { Update-PresetSelection; Update-Hero; Update-Status; $script:nvTile.Visibility = 'Collapsed' }
Load-GfxControls

if ($ValidateOnly) {
    foreach ($k in $pages.Keys) { Show-Page $k }
    if (-not $script:compat) { Set-ProbeResult (Invoke-LfGpuProbe) }
    $window.Close()
    Write-Output "[PASS] Launcher $(Get-LfVersion): janela montada, $($script:presetButtons.Count) cartões de preset, GPU: $($script:compat.Name)"
    exit 0
}

try {
    [void]$window.ShowDialog()
} catch {
    $msg = $_ | Out-String
    New-Item -ItemType Directory -Force $P.Logs | Out-Null
    Write-LfText (Join-Path $P.Logs 'launcher-erro.log') $msg
    [System.Windows.MessageBox]::Show("O launcher encontrou um erro e foi fechado.`n`n$($_.Exception.Message)`n`nDetalhes em logs\launcher-erro.log", 'Larp-Fall') | Out-Null
    exit 1
}
