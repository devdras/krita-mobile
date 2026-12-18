/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#ifndef TOUCHSTUDIOIMAGEPROVIDER_H
#define TOUCHSTUDIOIMAGEPROVIDER_H

#include <QPointer>
#include <QQuickImageProvider>

class TouchStudioController;

/**
 * Provides:
 *  - image://touchstudio/icon/<name>/<hexcolor>  -> crisp QPainter vector HUD icons (no font glyph issues)
 *  - image://touchstudio/preset/<row>            -> real Krita brush preset thumbnail (matches desktop mode)
 */
class TouchStudioImageProvider : public QQuickImageProvider
{
public:
    explicit TouchStudioImageProvider(TouchStudioController *controller);

    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;

private:
    QImage renderVectorIcon(const QString &name, const QColor &color, int px) const;

    QPointer<TouchStudioController> m_controller;
};

#endif // TOUCHSTUDIOIMAGEPROVIDER_H
