package dev.turnia.turnia
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class TurniaWidget : HomeWidgetProvider() {
 override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
  for(id in ids) {
   val view=RemoteViews(context.packageName,R.layout.turnia_widget)
   view.setTextViewText(R.id.widget_title,"Turnia · "+data.getString("title","Tu agenda"))
   val minutes=((((data.all["start"] as? Number)?.toLong() ?: 0L)-System.currentTimeMillis())/60000).coerceAtLeast(0)
   view.setTextViewText(R.id.widget_detail,data.getString("detail","Abre Turnia para planificar"))
   view.setTextViewText(R.id.widget_remaining,if(((data.all["start"] as? Number)?.toLong() ?: 0L)==0L) "" else if(minutes==0L) "En curso" else "En ~"+(if(minutes>=60) "${minutes/60} h" else "$minutes min"))
   val intent=Intent(context,MainActivity::class.java).putExtra("turnia_day",data.getString("day",""))
   view.setOnClickPendingIntent(R.id.widget_root,PendingIntent.getActivity(context,id,intent,PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
   manager.updateAppWidget(id,view)
  }
 }
 override fun onAppWidgetOptionsChanged(context:Context,manager:AppWidgetManager,id:Int,options:Bundle){
  super.onAppWidgetOptionsChanged(context,manager,id,options)
  onUpdate(context,manager,intArrayOf(id))
 }
}
