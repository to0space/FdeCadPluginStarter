using Autodesk.AutoCAD.ApplicationServices;
using Autodesk.AutoCAD.DatabaseServices;
using Autodesk.AutoCAD.EditorInput;
using Autodesk.AutoCAD.Geometry;
using Autodesk.AutoCAD.Runtime;

[assembly: CommandClass(typeof(FdeCadPluginStarter.HelloCommand))]

namespace FdeCadPluginStarter
{
    /// <summary>
    /// Minimal command used only to verify that build, load and AutoCAD database access work.
    /// </summary>
    public sealed class HelloCommand
    {
        public const string CommandName = "FDEHELLO";

        [CommandMethod(CommandName, CommandFlags.Modal)]
        public void Execute()
        {
            Document document = Application.DocumentManager.MdiActiveDocument;
            if (document == null)
            {
                return;
            }

            Database database = document.Database;
            Editor editor = document.Editor;

            using (Transaction transaction = database.TransactionManager.StartTransaction())
            {
                BlockTable blockTable = (BlockTable)transaction.GetObject(
                    database.BlockTableId,
                    OpenMode.ForRead);
                BlockTableRecord modelSpace = (BlockTableRecord)transaction.GetObject(
                    blockTable[BlockTableRecord.ModelSpace],
                    OpenMode.ForWrite);

                Line line = new Line(
                    new Point3d(0.0, 0.0, 0.0),
                    new Point3d(100.0, 100.0, 0.0));
                modelSpace.AppendEntity(line);
                transaction.AddNewlyCreatedDBObject(line, true);

                transaction.Commit();
            }

            editor.WriteMessage("\nFDE_HELLO_OK - plug-in loaded and a sample line was created.\n");
        }
    }
}
