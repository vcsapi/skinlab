#include "ImportService.h"

#include "../domain/ValidationService.h"

#include <QColor>
#include <QFileInfo>
#include <QImage>
#include <QVector>

namespace skinlab {

namespace {

struct UvRect {
    int x;
    int y;
    int w;
    int h;
};

static QVector<UvRect> overlayRegions(SkinFormat format)
{
    QVector<UvRect> regions {
        // Head overlay (present in 64x32 and 64x64)
        {40, 0, 8, 8},
        {48, 0, 8, 8},
        {32, 8, 8, 8},
        {40, 8, 8, 8},
        {48, 8, 8, 8},
        {56, 8, 8, 8},
    };

    if (format == SkinFormat::Format64x32) {
        return regions;
    }

    // 64x64-only overlay regions
    const QVector<UvRect> extra {
        {20, 32, 8, 4},
        {28, 32, 8, 4},
        {16, 36, 4, 12},
        {20, 36, 8, 12},
        {28, 36, 4, 12},
        {32, 36, 8, 12},

        {44, 32, 4, 4},
        {48, 32, 4, 4},
        {40, 36, 4, 12},
        {44, 36, 4, 12},
        {48, 36, 4, 12},
        {52, 36, 4, 12},

        {4, 32, 4, 4},
        {8, 32, 4, 4},
        {0, 36, 4, 12},
        {4, 36, 4, 12},
        {8, 36, 4, 12},
        {12, 36, 4, 12},

        {52, 48, 4, 4},
        {56, 48, 4, 4},
        {48, 52, 4, 12},
        {52, 52, 4, 12},
        {56, 52, 4, 12},
        {60, 52, 4, 12},

        {4, 48, 4, 4},
        {8, 48, 4, 4},
        {0, 52, 4, 12},
        {4, 52, 4, 12},
        {8, 52, 4, 12},
        {12, 52, 4, 12},
    };
    regions += extra;
    return regions;
}

static void clearRect(QImage &image, const UvRect &rect)
{
    const int maxY = qMin(image.height(), rect.y + rect.h);
    const int maxX = qMin(image.width(), rect.x + rect.w);
    for (int y = qMax(0, rect.y); y < maxY; ++y) {
        for (int x = qMax(0, rect.x); x < maxX; ++x) {
            image.setPixelColor(x, y, QColor(0, 0, 0, 0));
        }
    }
}

static void copyRect(const QImage &source, QImage &target, const UvRect &rect)
{
    const int maxY = qMin(source.height(), rect.y + rect.h);
    const int maxX = qMin(source.width(), rect.x + rect.w);
    for (int y = qMax(0, rect.y); y < maxY; ++y) {
        for (int x = qMax(0, rect.x); x < maxX; ++x) {
            target.setPixelColor(x, y, source.pixelColor(x, y));
        }
    }
}

}

ValidationResult ImportService::importPng(const QString &path, SkinProject &projectOut)
{
    QImage image(path);
    return importImage(image, QFileInfo(path).completeBaseName(), projectOut);
}

ValidationResult ImportService::importImage(const QImage &image, const QString &projectName, SkinProject &projectOut)
{
    const ValidationResult validation = ValidationService::validateImage(image);
    if (!validation.ok) {
        return validation;
    }

    const auto format = image.height() == 64 ? SkinFormat::Format64x64 : SkinFormat::Format64x32;
    projectOut = SkinProject::createBlank(projectName.trimmed().isEmpty() ? QStringLiteral("Imported Skin") : projectName,
                                          format,
                                          SkinModelType::Steve);
    projectOut.texture = SkinTexture::fromImage(image);
    projectOut.ensureLayerStack();

    QImage baseImage = image;
    QImage overlayImage(image.width(), image.height(), QImage::Format_RGBA8888);
    overlayImage.fill(Qt::transparent);
    const QVector<UvRect> overlays = overlayRegions(format);
    for (const UvRect &rect : overlays) {
        copyRect(image, overlayImage, rect);
        clearRect(baseImage, rect);
    }

    if (!projectOut.layers.isEmpty()) {
        projectOut.layers[0].texture = SkinTexture::fromImage(baseImage);
        if (projectOut.layers.size() > 1) {
            projectOut.layers[1].texture = SkinTexture::fromImage(overlayImage);
        }
        const QString baseLayerId = projectOut.firstLayerIdByKind(QStringLiteral("Base"));
        projectOut.selectedLayerId = baseLayerId.isEmpty()
            ? projectOut.layers.constFirst().id
            : baseLayerId;
    }
    return ValidationResult::success();
}

}
