/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "TouchStudioImageProvider.h"
#include "TouchStudioController.h"

#include <cmath>
#include <QPainter>
#include <QPainterPath>
#include <QPen>

TouchStudioImageProvider::TouchStudioImageProvider(TouchStudioController *controller)
    : QQuickImageProvider(QQuickImageProvider::Image)
    , m_controller(controller)
{
}

QImage TouchStudioImageProvider::requestImage(const QString &id, QSize *size, const QSize &requestedSize)
{
    const QString cleanId = id.section(QLatin1Char('?'), 0, 0);
    const QStringList parts = cleanId.split(QLatin1Char('/'), Qt::SkipEmptyParts);

    if (parts.size() >= 2 && parts[0] == QStringLiteral("layer")) {
        const int idx = parts[1].toInt();
        QImage img = m_controller ? m_controller->layerThumbnail(idx) : QImage();
        if (img.isNull()) {
            img = QImage(48, 48, QImage::Format_ARGB32_Premultiplied);
            img.fill(QColor(QStringLiteral("#22222C")));
        }
        if (size) {
            *size = img.size();
        }
        return img;
    }

    if (parts.size() >= 2 && parts[0] == QStringLiteral("doc")) {
        const int idx = parts[1].toInt();
        QImage img = m_controller ? m_controller->recentDocumentThumbnail(idx) : QImage();
        if (img.isNull()) {
            img = QImage(2, 2, QImage::Format_ARGB32_Premultiplied);
            img.fill(Qt::transparent);
        }
        if (size) {
            *size = img.size();
        }
        return img;
    }

    if (parts.size() >= 2 && parts[0] == QStringLiteral("preset")) {
        const int row = parts[1].toInt();
        QImage img;
        if (m_controller) {
            img = m_controller->brushPresetThumbnail(row);
        }
        if (img.isNull()) {
            img = QImage(96, 96, QImage::Format_ARGB32_Premultiplied);
            img.fill(QColor(QStringLiteral("#232330")));
        }
        if (requestedSize.isValid() && !requestedSize.isEmpty()) {
            img = img.scaled(requestedSize, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        }
        if (size) {
            *size = img.size();
        }
        return img;
    }

    if (parts.size() >= 2 && parts[0] == QStringLiteral("icon")) {
        const QString name = parts[1];
        QColor color(QStringLiteral("#EAEAF0"));
        if (parts.size() >= 3) {
            QColor parsed(QLatin1Char('#') + parts[2]);
            if (parsed.isValid()) {
                color = parsed;
            }
        }
        const int px = (requestedSize.isValid() && requestedSize.width() > 0)
                           ? qBound(24, requestedSize.width(), 128)
                           : 48;
        QImage img = renderVectorIcon(name, color, px);
        if (size) {
            *size = img.size();
        }
        return img;
    }

    QImage fallback(32, 32, QImage::Format_ARGB32_Premultiplied);
    fallback.fill(Qt::transparent);
    if (size) {
        *size = fallback.size();
    }
    return fallback;
}

QImage TouchStudioImageProvider::renderVectorIcon(const QString &name, const QColor &color, int px) const
{
    QImage img(px, px, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);

    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.scale(px / 24.0, px / 24.0);

    QPen pen(color, 1.9, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin);
    p.setPen(pen);
    p.setBrush(Qt::NoBrush);

    if (name == QStringLiteral("menu")) {
        p.drawLine(QPointF(4, 6.5), QPointF(20, 6.5));
        p.drawLine(QPointF(4, 12.0), QPointF(20, 12.0));
        p.drawLine(QPointF(4, 17.5), QPointF(20, 17.5));
    } else if (name == QStringLiteral("gallery")) {
        p.drawRoundedRect(QRectF(3.5, 3.5, 7, 7), 1.6, 1.6);
        p.drawRoundedRect(QRectF(13.5, 3.5, 7, 7), 1.6, 1.6);
        p.drawRoundedRect(QRectF(3.5, 13.5, 7, 7), 1.6, 1.6);
        p.drawRoundedRect(QRectF(13.5, 13.5, 7, 7), 1.6, 1.6);
    } else if (name == QStringLiteral("adjustments")) {
        // 3 horizontal sliders
        p.drawLine(QPointF(4, 6.5), QPointF(20, 6.5));
        p.drawLine(QPointF(4, 12.0), QPointF(20, 12.0));
        p.drawLine(QPointF(4, 17.5), QPointF(20, 17.5));
        p.setBrush(color);
        p.drawEllipse(QPointF(9, 6.5), 2.1, 2.1);
        p.drawEllipse(QPointF(15, 12.0), 2.1, 2.1);
        p.drawEllipse(QPointF(10, 17.5), 2.1, 2.1);
    } else if (name == QStringLiteral("selection")) {
        QPen dashed(color, 1.9, Qt::DashLine, Qt::RoundCap, Qt::RoundJoin);
        dashed.setDashPattern({2.5, 2.5});
        p.setPen(dashed);
        p.drawRoundedRect(QRectF(4.5, 4.5, 15, 15), 2.5, 2.5);
    } else if (name == QStringLiteral("transform")) {
        // Move / transform 4-way arrows
        p.drawLine(QPointF(12, 3.5), QPointF(12, 20.5));
        p.drawLine(QPointF(3.5, 12), QPointF(20.5, 12));
        p.drawLine(QPointF(9.5, 6), QPointF(12, 3.5));
        p.drawLine(QPointF(14.5, 6), QPointF(12, 3.5));
        p.drawLine(QPointF(9.5, 18), QPointF(12, 20.5));
        p.drawLine(QPointF(14.5, 18), QPointF(12, 20.5));
        p.drawLine(QPointF(6, 9.5), QPointF(3.5, 12));
        p.drawLine(QPointF(6, 14.5), QPointF(3.5, 12));
        p.drawLine(QPointF(18, 9.5), QPointF(20.5, 12));
        p.drawLine(QPointF(18, 14.5), QPointF(20.5, 12));
    } else if (name == QStringLiteral("brush")) {
        // Angled brush / nib
        QPainterPath path;
        path.moveTo(18.5, 4.5);
        path.lineTo(19.5, 5.5);
        path.lineTo(10.5, 14.5);
        path.lineTo(9.5, 13.5);
        path.closeSubpath();
        p.drawPath(path);
        QPainterPath tip;
        tip.moveTo(9.5, 13.5);
        tip.quadTo(5.5, 14.5, 4.5, 19.5);
        tip.quadTo(9.5, 18.5, 10.5, 14.5);
        p.setBrush(color);
        p.drawPath(tip);
    } else if (name == QStringLiteral("smudge")) {
        // Droplet / blend finger wave
        QPainterPath drop;
        drop.moveTo(12, 4);
        drop.cubicTo(16.5, 9.5, 18, 12.5, 18, 15);
        drop.arcTo(QRectF(6, 9, 12, 12), 0, -180);
        drop.cubicTo(6, 12.5, 7.5, 9.5, 12, 4);
        p.drawPath(drop);
    } else if (name == QStringLiteral("eraser")) {
        QPainterPath er;
        er.moveTo(7.5, 18.5);
        er.lineTo(15.5, 18.5);
        er.moveTo(4.5, 13.5);
        er.lineTo(13.5, 4.5);
        er.lineTo(19.5, 10.5);
        er.lineTo(11.5, 18.5);
        er.lineTo(7.5, 18.5);
        er.closeSubpath();
        p.drawPath(er);
        p.drawLine(QPointF(9.5, 8.5), QPointF(15.5, 14.5));
    } else if (name == QStringLiteral("fill")) {
        // Paint bucket
        QPainterPath b;
        b.moveTo(5, 12);
        b.lineTo(12, 5);
        b.lineTo(18, 11);
        b.lineTo(11, 18);
        b.closeSubpath();
        p.drawPath(b);
        p.setBrush(color);
        p.drawEllipse(QPointF(19, 16.5), 2.0, 2.6);
    } else if (name == QStringLiteral("layers")) {
        // Stacked diamonds
        QPainterPath top;
        top.moveTo(12, 4);
        top.lineTo(20, 8.5);
        top.lineTo(12, 13);
        top.lineTo(4, 8.5);
        top.closeSubpath();
        p.drawPath(top);
        p.drawLine(QPointF(4, 12.8), QPointF(12, 17.3));
        p.drawLine(QPointF(12, 17.3), QPointF(20, 12.8));
        p.drawLine(QPointF(4, 16.5), QPointF(12, 21.0));
        p.drawLine(QPointF(12, 21.0), QPointF(20, 16.5));
    } else if (name == QStringLiteral("eyedropper")) {
        // Target / pipette ring
        p.drawEllipse(QPointF(12, 12), 6.5, 6.5);
        p.drawLine(QPointF(12, 3), QPointF(12, 6));
        p.drawLine(QPointF(12, 18), QPointF(12, 21));
        p.drawLine(QPointF(3, 12), QPointF(6, 12));
        p.drawLine(QPointF(18, 12), QPointF(21, 12));
        p.setBrush(color);
        p.drawEllipse(QPointF(12, 12), 2.0, 2.0);
    } else if (name == QStringLiteral("undo")) {
        QPainterPath arc;
        arc.moveTo(7, 9);
        arc.lineTo(14.5, 9);
        arc.arcTo(QRectF(10, 9, 9.5, 9.5), 90, -180);
        arc.lineTo(9, 18.5);
        p.drawPath(arc);
        p.drawLine(QPointF(10.5, 5.5), QPointF(6.5, 9));
        p.drawLine(QPointF(10.5, 12.5), QPointF(6.5, 9));
    } else if (name == QStringLiteral("redo")) {
        QPainterPath arc;
        arc.moveTo(17, 9);
        arc.lineTo(9.5, 9);
        arc.arcTo(QRectF(4.5, 9, 9.5, 9.5), 90, 180);
        arc.lineTo(15, 18.5);
        p.drawPath(arc);
        p.drawLine(QPointF(13.5, 5.5), QPointF(17.5, 9));
        p.drawLine(QPointF(13.5, 12.5), QPointF(17.5, 9));
    } else if (name == QStringLiteral("eye")) {
        QPainterPath eye;
        eye.moveTo(3, 12);
        eye.quadTo(12, 4.5, 21, 12);
        eye.quadTo(12, 19.5, 3, 12);
        p.drawPath(eye);
        p.setBrush(color);
        p.drawEllipse(QPointF(12, 12), 2.6, 2.6);
    } else if (name == QStringLiteral("eye-off")) {
        QPainterPath eye;
        eye.moveTo(3, 12);
        eye.quadTo(12, 5.5, 21, 12);
        eye.quadTo(12, 18.5, 3, 12);
        p.drawPath(eye);
        p.drawLine(QPointF(4, 20), QPointF(20, 4));
    } else if (name == QStringLiteral("add")) {
        p.drawLine(QPointF(12, 5), QPointF(12, 19));
        p.drawLine(QPointF(5, 12), QPointF(19, 12));
    } else if (name == QStringLiteral("close")) {
        p.drawLine(QPointF(6, 6), QPointF(18, 18));
        p.drawLine(QPointF(18, 6), QPointF(6, 18));
    } else if (name == QStringLiteral("play")) {
        QPainterPath tri;
        tri.moveTo(7, 5);
        tri.lineTo(19, 12);
        tri.lineTo(7, 19);
        tri.closeSubpath();
        p.setBrush(color);
        p.drawPath(tri);
    } else if (name == QStringLiteral("pause")) {
        p.setBrush(color);
        p.drawRoundedRect(QRectF(6.5, 5, 3.8, 14), 1, 1);
        p.drawRoundedRect(QRectF(13.7, 5, 3.8, 14), 1, 1);
    } else if (name == QStringLiteral("prev")) {
        p.drawLine(QPointF(15.5, 6), QPointF(8.5, 12));
        p.drawLine(QPointF(15.5, 18), QPointF(8.5, 12));
    } else if (name == QStringLiteral("next")) {
        p.drawLine(QPointF(8.5, 6), QPointF(15.5, 12));
        p.drawLine(QPointF(8.5, 18), QPointF(15.5, 12));
    } else if (name == QStringLiteral("more")) {
        p.setBrush(color);
        p.drawEllipse(QPointF(6, 12), 1.6, 1.6);
        p.drawEllipse(QPointF(12, 12), 1.6, 1.6);
        p.drawEllipse(QPointF(18, 12), 1.6, 1.6);
    } else if (name == QStringLiteral("group")) {
        p.drawRoundedRect(QRectF(3.5, 6, 17, 13), 2, 2);
        p.drawLine(QPointF(3.5, 9.5), QPointF(10, 9.5));
    } else if (name == QStringLiteral("grip")) {
        p.setBrush(color);
        p.setPen(Qt::NoPen);
        for (int row = 0; row < 2; ++row) {
            for (int col = 0; col < 3; ++col) {
                p.drawEllipse(QPointF(6.5 + col * 5.5, 9.5 + row * 5.0), 1.5, 1.5);
            }
        }
    } else if (name == QStringLiteral("collapse")) {
        p.drawRoundedRect(QRectF(4, 4, 16, 16), 3, 3);
        p.drawLine(QPointF(8, 12), QPointF(16, 12));
    } else if (name == QStringLiteral("radial")) {
        p.drawEllipse(QPointF(12, 12), 7.5, 7.5);
        p.setBrush(color);
        p.drawEllipse(QPointF(12, 12), 2.2, 2.2);
    } else if (name == QStringLiteral("history")) {
        // Clock / Undo History icon
        p.drawArc(QRectF(4.5, 4.5, 15, 15), 40 * 16, 280 * 16);
        p.drawLine(QPointF(12, 8), QPointF(12, 12.2));
        p.drawLine(QPointF(12, 12.2), QPointF(15.2, 14.2));
        p.drawLine(QPointF(4.5, 7.5), QPointF(4.5, 11.2));
        p.drawLine(QPointF(4.5, 11.2), QPointF(8.2, 11.2));
    } else if (name == QStringLiteral("tools")) {
        // Compass / Studio Tools diamond + center dot
        p.drawRoundedRect(QRectF(4, 4, 7, 7), 1.8, 1.8);
        p.drawRoundedRect(QRectF(13, 4, 7, 7), 1.8, 1.8);
        p.drawRoundedRect(QRectF(4, 13, 7, 7), 1.8, 1.8);
        p.drawEllipse(QPointF(16.5, 16.5), 3.5, 3.5);
    } else if (name == QStringLiteral("size")) {
        // Concentric brush size circles
        p.drawEllipse(QPointF(12, 12), 7.5, 7.5);
        p.setBrush(color);
        p.drawEllipse(QPointF(12, 12), 3.0, 3.0);
    } else if (name == QStringLiteral("opacity")) {
        // Half-filled circle (opacity)
        p.drawEllipse(QPointF(12, 12), 7.5, 7.5);
        QPainterPath half;
        half.moveTo(12, 4.5);
        half.arcTo(QRectF(4.5, 4.5, 15, 15), 90, 180);
        half.closeSubpath();
        p.setBrush(color);
        p.drawPath(half);
    } else if (name == QStringLiteral("star") || name == QStringLiteral("star-filled")) {
        QPainterPath st;
        for (int i = 0; i < 10; ++i) {
            const double r = (i % 2 == 0) ? 8.2 : 3.7;
            const double a = (i * 36.0 - 90.0) * M_PI / 180.0;
            const QPointF pt(12.0 + std::cos(a) * r, 12.0 + std::sin(a) * r);
            if (i == 0) st.moveTo(pt); else st.lineTo(pt);
        }
        st.closeSubpath();
        if (name == QStringLiteral("star-filled")) p.setBrush(color);
        p.drawPath(st);
    } else {
        // Default rounded square
        p.drawRoundedRect(QRectF(5, 5, 14, 14), 3, 3);
    }

    p.end();
    return img;
}
