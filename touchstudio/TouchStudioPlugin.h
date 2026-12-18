/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#ifndef TOUCHSTUDIOPLUGIN_H
#define TOUCHSTUDIOPLUGIN_H

#include <KisActionPlugin.h>
#include <QPointer>

class TouchStudioController;
class TouchStudioOverlay;

class TouchStudioPlugin : public KisActionPlugin
{
    Q_OBJECT
public:
    TouchStudioPlugin(QObject *parent, const QVariantList &);
    ~TouchStudioPlugin() override;

private:
    QPointer<TouchStudioController> m_controller;
    QPointer<TouchStudioOverlay> m_overlay;
};

#endif // TOUCHSTUDIOPLUGIN_H
