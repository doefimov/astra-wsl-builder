DIST_DIR := dist
ASTRA17 ?= 1.7.11
ASTRA18 ?= 1.8.7

ifeq ($(OS),Windows_NT)
    RM    = powershell -Command "Remove-Item -Recurse -Force -ErrorAction SilentlyContinue"
    MKDIR = powershell -Command "New-Item -ItemType Directory -Force -Path"
else
    RM    = rm -rf
    MKDIR = mkdir -p
endif

.PHONY: all build18 build17 clean

all: build18 build17

build17 build18: build%:
	$(MKDIR) $(DIST_DIR)
	docker build --platform linux/amd64 \
	    --build-arg BASE_IMAGE=registry.astralinux.ru/library/astra/ubi$*:$(ASTRA$*) \
	    --build-arg VERSION=$* \
	    -t astra-wsl:$(ASTRA$*) .
	docker create --platform linux/amd64 --name astra-wsl-export-$* astra-wsl:$(ASTRA$*) /bin/true
	docker export astra-wsl-export-$* -o $(DIST_DIR)/AstraSE$*-$(ASTRA$*).wsl
	docker rm astra-wsl-export-$*

clean:
	$(RM) $(DIST_DIR)
	docker rmi -f astra-wsl:$(ASTRA18) astra-wsl:$(ASTRA17)
