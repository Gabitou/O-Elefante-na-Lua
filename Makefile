# O Elefante na Lua — Makefile
# Cross-platform build targets
# Desenvolvido por Gabo

BINARY_NAME = OElefanteNaLua
GO_DIR = server
VERSION = 1.0.0

# Arquivos de desenvolvimento excluidos dos pacotes
EXCLUDE_FILES = CLAUDE.md 0_vision.md Makefile build.ps1

.PHONY: all run build-windows build-linux build-all clean package-deb package-rpm package-win package-all

# Default: run dev server
all: run

# Run development server
run:
	cd $(GO_DIR) && go run main.go

# Build for Windows (amd64)
build-windows:
	cd $(GO_DIR) && GOOS=windows GOARCH=amd64 go build -ldflags="-H=windowsgui -s -w" -o ../dist/windows/$(BINARY_NAME).exe main.go
	@echo "✅ Windows build: dist/windows/$(BINARY_NAME).exe"

# Build for Linux (amd64)
build-linux:
	cd $(GO_DIR) && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -ldflags="-s -w" -o ../dist/linux/$(BINARY_NAME) main.go
	@echo "✅ Linux build: dist/linux/$(BINARY_NAME)"

# Build all platforms
build-all: build-windows build-linux

# Copy game files to target dir (no dev files)
define copy-game-files
	cp -r public $(1)/
	cp -r src $(1)/
	cp -r locales $(1)/
	@if [ -d assets ]; then cp -r assets $(1)/; fi
endef

# Package Windows (zip)
package-win: build-windows
	mkdir -p dist/release
	$(call copy-game-files,dist/windows)
	cd dist && zip -r release/$(BINARY_NAME)-$(VERSION)-win64.zip windows/
	@echo "📦 Windows package: dist/release/$(BINARY_NAME)-$(VERSION)-win64.zip"

# Verify no dev files in dist
verify-clean:
	@echo "🔍 Verificando ausência de arquivos de desenvolvimento..."
	@for f in $(EXCLUDE_FILES); do \
		if find dist/ -name "$$f" 2>/dev/null | grep -q .; then \
			echo "❌ Arquivo de dev encontrado: $$f"; exit 1; \
		fi; \
	done
	@if find dist/ -name "CLAUDE.md" -o -name ".gemini" -o -name ".agent" 2>/dev/null | grep -q .; then \
		echo "❌ Traces de desenvolvimento encontrados!"; exit 1; \
	fi
	@echo "✅ Nenhum arquivo de desenvolvimento nos pacotes."

# Package Debian (.deb)
package-deb: build-linux
	mkdir -p dist/deb/DEBIAN
	mkdir -p dist/deb/usr/lib/elefante-na-lua
	mkdir -p dist/deb/usr/bin
	mkdir -p dist/deb/usr/share/applications
	cp dist/linux/$(BINARY_NAME) dist/deb/usr/lib/elefante-na-lua/
	chmod +x dist/deb/usr/lib/elefante-na-lua/$(BINARY_NAME)
	$(call copy-game-files,dist/deb/usr/lib/elefante-na-lua)
	@echo 'Package: elefante-na-lua' > dist/deb/DEBIAN/control
	@echo 'Version: $(VERSION)' >> dist/deb/DEBIAN/control
	@echo 'Architecture: amd64' >> dist/deb/DEBIAN/control
	@echo 'Maintainer: Gabo' >> dist/deb/DEBIAN/control
	@echo 'Description: O Elefante na Lua - Jogo educativo RPG sobre PostgreSQL' >> dist/deb/DEBIAN/control
	@echo ' Um jogo de RPG de turnos educativo que ensina administracao' >> dist/deb/DEBIAN/control
	@echo ' de PostgreSQL atraves de combate verbal.' >> dist/deb/DEBIAN/control
	@echo 'Recommends: firefox | chromium | google-chrome-stable' >> dist/deb/DEBIAN/control
	@printf '#!/bin/bash\nln -sf /usr/lib/elefante-na-lua/$(BINARY_NAME) /usr/bin/elefante-na-lua\nchmod +x /usr/lib/elefante-na-lua/$(BINARY_NAME)\n' > dist/deb/DEBIAN/postinst
	chmod 755 dist/deb/DEBIAN/postinst
	@echo '[Desktop Entry]' > dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Name=O Elefante na Lua' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Comment=Jogo educativo RPG sobre PostgreSQL' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Exec=/usr/bin/elefante-na-lua' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Type=Application' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Categories=Education;Game;' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	@echo 'Terminal=false' >> dist/deb/usr/share/applications/elefante-na-lua.desktop
	mkdir -p dist/release
	dpkg-deb --build dist/deb dist/release/elefante-na-lua_$(VERSION)_amd64.deb
	@echo "📦 Debian package: dist/release/elefante-na-lua_$(VERSION)_amd64.deb"

# Package RPM (.rpm) — requires rpmbuild
package-rpm: build-linux
	@echo "⚠️  RPM packaging requires rpmbuild. Use packaging/elefante.spec"
	@echo "   rpmbuild -bb packaging/elefante.spec"

# Package all
package-all: package-win package-deb
	@$(MAKE) verify-clean

# Clean build artifacts
clean:
	rm -rf dist/
