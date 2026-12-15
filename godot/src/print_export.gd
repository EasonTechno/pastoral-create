extends RefCounted
## Keep the local print even if the gallery provider is busy or out of space.
## MediaStore grants access to the app's own new row without library permission.

const ALBUM := "星穗谷"
const UNAVAILABLE := "无法连接系统相册，原图仍在画册中"
const UNSUPPORTED := "照片已留在画册，导出相册需要安卓 10 或更高版本"

static func export_photo(path: String, id: String) -> String:
 if not path.begins_with("user://") or ".." in path.split("/") or path.simplify_path()!=path or path.get_extension().to_lower()!="jpg":
  return "照片路径无效，请重新打开画册"
 if id.is_empty() or not id.is_valid_int() or id.left(1) in ["+","-"]:
  return "照片编号无效，请重新打开画册"
 if not FileAccess.file_exists(path):
  return "没有找到原图，请重新拍摄"
 var photo=FileAccess.open(path,FileAccess.READ)
 if not photo or photo.get_length()<4 or photo.get_buffer(3)!=PackedByteArray([255,216,255]):
  return "原图无法读取，请重新拍摄"
 if not OS.has_feature("android"):
  photo.close()
  var error=OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path))
  return "已打开照片所在位置" if error==OK else "无法打开文件夹，原图仍在画册中"
 if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):
  return UNAVAILABLE
 var java=Engine.get_singleton("JavaClassWrapper")
 var version=java.wrap("android.os.Build$VERSION")
 if not version or version.SDK_INT<29:return UNSUPPORTED
 var runtime=Engine.get_singleton("AndroidRuntime")
 var context=runtime.getApplicationContext()
 if not context:return UNAVAILABLE
 var resolver=context.getContentResolver()
 if java.get_exception()!=null or not resolver:return UNAVAILABLE
 photo.seek(0)
 var size=photo.get_length()
 var data=photo.get_buffer(size)
 photo.close()
 if data.size()!=size:return "照片读取不完整，请稍后重试"
 return _publish(java,resolver,data,id)

static func _publish(java, resolver, data: PackedByteArray, id: String) -> String:
 var uri_class=java.wrap("android.net.Uri")
 var values_class=java.wrap("android.content.ContentValues")
 if not uri_class or not values_class:return UNAVAILABLE
 var album=uri_class.parse("content://media/external_primary/images/media")
 if java.get_exception()!=null or not album:return UNAVAILABLE
 var values=values_class.ContentValues()
 if java.get_exception()!=null or not values:return UNAVAILABLE
 values.put("_display_name",ALBUM+"-"+id+".jpg")
 if java.get_exception()!=null:return UNAVAILABLE
 values.put("mime_type","image/jpeg")
 if java.get_exception()!=null:return UNAVAILABLE
 values.put("relative_path","Pictures/"+ALBUM+"/")
 if java.get_exception()!=null:return UNAVAILABLE
 values.put("is_pending",1)
 if java.get_exception()!=null:return UNAVAILABLE
 var item=resolver.insert(album,values)
 if java.get_exception()!=null or not item:
  return "相册未能创建图片，请检查存储空间"
 # Godot clears the last JNI exception on the next call. Capture failure
 # before closing, then check close too. Only publish a complete image.
 var stream=resolver.openOutputStream(item,"w")
 var ok=java.get_exception()==null and stream!=null
 if ok:
  stream.write(data,0,data.size())
  ok=java.get_exception()==null
  stream.close()
  if java.get_exception()!=null:ok=false
 if ok:
  values.clear()
  ok=java.get_exception()==null
 if ok:
  values.put("is_pending",0)
  ok=java.get_exception()==null
 if ok:
  var count=resolver.update(item,values,"",PackedStringArray())
  ok=java.get_exception()==null and count==1
 if not ok:
  resolver.delete(item,"",PackedStringArray())
  return "相册写入失败，原图仍在画册中"
 return "已存入系统相册「"+ALBUM+"」"
