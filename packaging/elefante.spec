Name:           elefante-na-lua
Version:        1.0.0
Release:        1%{?dist}
Summary:        Jogo educativo RPG sobre PostgreSQL
License:        MIT
URL:            https://github.com/gabo/elefante-na-lua

%description
O Elefante na Lua é um jogo de RPG de turnos educativo que ensina
administração de PostgreSQL através de combate verbal contra anomalias
técnicas personificadas.

%install
mkdir -p %{buildroot}/usr/lib/elefante-na-lua
mkdir -p %{buildroot}/usr/bin
mkdir -p %{buildroot}/usr/share/applications

cp -r %{_sourcedir}/dist/linux/OElefanteNaLua %{buildroot}/usr/lib/elefante-na-lua/
cp -r %{_sourcedir}/public %{buildroot}/usr/lib/elefante-na-lua/
cp -r %{_sourcedir}/src %{buildroot}/usr/lib/elefante-na-lua/
cp -r %{_sourcedir}/locales %{buildroot}/usr/lib/elefante-na-lua/

ln -sf /usr/lib/elefante-na-lua/OElefanteNaLua %{buildroot}/usr/bin/elefante-na-lua

cat > %{buildroot}/usr/share/applications/elefante-na-lua.desktop << EOF
[Desktop Entry]
Name=O Elefante na Lua
Comment=Jogo educativo RPG sobre PostgreSQL
Exec=/usr/bin/elefante-na-lua
Type=Application
Categories=Education;Game;
EOF

%files
/usr/lib/elefante-na-lua/
/usr/bin/elefante-na-lua
/usr/share/applications/elefante-na-lua.desktop

%changelog
* Fri Feb 13 2026 Gabo - 1.0.0-1
- Initial release
