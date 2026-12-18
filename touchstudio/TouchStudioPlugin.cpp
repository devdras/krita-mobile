/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "TouchStudioPlugin.h"
#include "TouchStudioController.h"
#include "TouchStudioOverlay.h"

#include <klocalizedstring.h>
#include <kpluginfactory.h>
#include <kis_action.h>
#include <KisViewManager.h>

K_PLUGIN_FACTORY_WITH_JSON(TouchStudioPluginFactory, "kritatouchstudio.json", registerPlugin<TouchStudioPlugin>();)

TouchStudioPlugin::TouchStudioPlugin(QObject *parent, const QVariantList &)
    : KisActionPlugin(parent)
{
    m_controller = new TouchStudioController(viewManager(), this);
    m_overlay = new TouchStudioOverlay(viewManager(), m_controller, this);

    KisAction *toggleAction = new KisAction(i18n("Touch Studio Mode"), this);
    toggleAction->setCheckable(true);
    toggleAction->setChecked(m_controller->touchStudioEnabled());
    addAction(QStringLiteral("toggle_touch_studio_mode"), toggleAction);

    connect(toggleAction, &QAction::toggled,
            m_controller, &TouchStudioController::setTouchStudioEnabled);
    connect(m_controller, &TouchStudioController::touchStudioEnabledChanged,
            toggleAction, &QAction::setChecked);
}

TouchStudioPlugin::~TouchStudioPlugin() = default;

#include "TouchStudioPlugin.moc"
